resource "azurerm_function_app_flex_consumption" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id
  enabled             = var.enabled

  runtime_name           = var.runtime_name
  runtime_version        = var.runtime_version
  instance_memory_in_mb  = var.instance_memory_in_mb
  maximum_instance_count = var.maximum_instance_count
  http_concurrency       = var.http_concurrency

  dynamic "always_ready" {
    for_each = var.always_ready

    content {
      name           = always_ready.key
      instance_count = always_ready.value
    }
  }

  storage_container_type            = "blobContainer"
  storage_container_endpoint        = var.storage_container_endpoint
  storage_authentication_type       = var.storage_authentication_type
  storage_access_key                = var.storage_authentication_type == "StorageAccountConnectionString" ? var.storage_access_key : null
  storage_user_assigned_identity_id = var.storage_authentication_type == "UserAssignedIdentity" ? var.storage_user_assigned_identity_id : null

  dynamic "identity" {
    for_each = var.identity_type != "None" ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = contains([for value in split(",", var.identity_type) : trimspace(value)], "UserAssigned") ? var.user_assigned_identity_ids : null
    }
  }

  virtual_network_subnet_id                      = var.vnet_integration_subnet_id
  public_network_access_enabled                  = var.public_network_access_enabled
  https_only                                     = var.https_only
  webdeploy_publish_basic_authentication_enabled = var.webdeploy_publish_basic_authentication_enabled
  client_certificate_enabled                     = var.client_certificate_enabled
  client_certificate_mode                        = var.client_certificate_mode

  # The provider does not set identity-based host storage settings for Flex apps
  app_settings = merge(
    var.app_settings,
    var.storage_authentication_type == "StorageAccountConnectionString" ? {} : {
      AzureWebJobsStorage__accountName = regex("^https://([a-z0-9]{3,24})\\.", var.storage_container_endpoint)[0]
      AzureWebJobsStorage__credential  = "managedidentity"
    },
    var.storage_authentication_type == "UserAssignedIdentity" ? {
      AzureWebJobsStorage__clientId = var.user_assigned_identity_client_id
    } : {},
    var.application_insights_entra_auth_enabled ? {
      APPLICATIONINSIGHTS_AUTHENTICATION_STRING = var.user_assigned_identity_client_id != null ? "ClientId=${var.user_assigned_identity_client_id};Authorization=AAD" : "Authorization=AAD"
    } : {},
    var.host_id != null ? { AzureFunctionsWebHost__hostid = var.host_id } : {}
  )

  dynamic "connection_string" {
    for_each = var.connection_strings

    content {
      name  = connection_string.key
      type  = connection_string.value.type
      value = connection_string.value.value
    }
  }

  site_config {
    application_insights_connection_string = var.application_insights_connection_string
    minimum_tls_version                    = var.minimum_tls_version
    scm_minimum_tls_version                = var.minimum_tls_version
    http2_enabled                          = var.http2_enabled
    health_check_path                      = var.health_check_path
    health_check_eviction_time_in_min      = var.health_check_path != null ? var.health_check_eviction_time_in_min : null
    ip_restriction_default_action          = var.ip_restriction_default_action
    scm_use_main_ip_restriction            = true

    dynamic "ip_restriction" {
      for_each = var.ip_restrictions

      content {
        name                      = ip_restriction.key
        priority                  = ip_restriction.value.priority
        action                    = ip_restriction.value.action
        ip_address                = ip_restriction.value.ip_address
        service_tag               = ip_restriction.value.service_tag
        virtual_network_subnet_id = ip_restriction.value.virtual_network_subnet_id
        description               = ip_restriction.value.description
      }
    }

    dynamic "cors" {
      for_each = var.cors == null ? [] : [var.cors]

      content {
        allowed_origins     = cors.value.allowed_origins
        support_credentials = cors.value.support_credentials
      }
    }
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = var.storage_authentication_type != "StorageAccountConnectionString" || var.storage_access_key != null
      error_message = "storage_access_key is required when storage_authentication_type is StorageAccountConnectionString."
    }

    precondition {
      condition = var.storage_authentication_type != "UserAssignedIdentity" || (
        var.storage_user_assigned_identity_id != null &&
        var.user_assigned_identity_client_id != null &&
        contains([for id in var.user_assigned_identity_ids : lower(id)], lower(coalesce(var.storage_user_assigned_identity_id, "x")))
      )
      error_message = "UserAssignedIdentity storage needs storage_user_assigned_identity_id and user_assigned_identity_client_id, and the identity must be in user_assigned_identity_ids."
    }

    precondition {
      condition     = var.storage_authentication_type != "SystemAssignedIdentity" || contains([for value in split(",", var.identity_type) : trimspace(value)], "SystemAssigned")
      error_message = "SystemAssignedIdentity storage requires identity_type to include SystemAssigned."
    }

    precondition {
      condition     = sum(concat([0], values(var.always_ready))) <= var.maximum_instance_count
      error_message = "The total always_ready instance count cannot exceed maximum_instance_count."
    }
  }
}

# azurerm re-adds AzureWebJobsStorage with an empty key on every change, which
# breaks identity-based storage (provider issues #29149, #33211). Needs Azure CLI.
resource "terraform_data" "remove_injected_storage_settings" {
  count = var.storage_authentication_type != "StorageAccountConnectionString" && var.remove_injected_storage_settings ? 1 : 0

  input = azurerm_function_app_flex_consumption.this.id

  provisioner "local-exec" {
    command = "az functionapp config appsettings delete --ids ${self.input} --setting-names AzureWebJobsStorage DEPLOYMENT_STORAGE_CONNECTION_STRING --only-show-errors --output none"
  }

  lifecycle {
    replace_triggered_by = [azurerm_function_app_flex_consumption.this]
  }
}

resource "azurerm_role_assignment" "this" {
  for_each = contains([for value in split(",", var.identity_type) : trimspace(value)], "SystemAssigned") ? var.role_assignments : {}

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  role_definition_id   = each.value.role_definition_id
  principal_id         = azurerm_function_app_flex_consumption.this.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.diagnostics_enabled ? 1 : 0

  name                           = var.diagnostic_setting_name
  target_resource_id             = azurerm_function_app_flex_consumption.this.id
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = "Dedicated"

  dynamic "enabled_log" {
    for_each = var.log_categories

    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.metric_categories

    content {
      category = enabled_metric.value
    }
  }

  lifecycle {
    precondition {
      condition     = var.log_analytics_workspace_id != null
      error_message = "log_analytics_workspace_id is required when diagnostics_enabled is true."
    }
  }
}
