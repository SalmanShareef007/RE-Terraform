# --------------------------------------------------
# FUNCTION APP (FLEX CONSUMPTION)
# --------------------------------------------------

resource "azurerm_function_app_flex_consumption" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id
  enabled             = var.enabled

  # --------------------------------------------------
  # RUNTIME AND SCALE
  # --------------------------------------------------

  runtime_name    = var.runtime_name
  runtime_version = var.runtime_version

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

  # --------------------------------------------------
  # HOST AND DEPLOYMENT STORAGE
  # --------------------------------------------------

  storage_container_type            = "blobContainer"
  storage_container_endpoint        = var.storage_container_endpoint
  storage_authentication_type       = var.storage_authentication_type
  storage_access_key                = local.storage_uses_connection_string ? var.storage_access_key : null
  storage_user_assigned_identity_id = local.storage_uses_user_identity ? var.storage_user_assigned_identity_id : null

  # --------------------------------------------------
  # MANAGED IDENTITY
  # --------------------------------------------------

  dynamic "identity" {
    for_each = local.identity_enabled ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = local.has_user_assigned_identity ? var.user_assigned_identity_ids : null
    }
  }

  # --------------------------------------------------
  # NETWORKING AND SECURITY
  # --------------------------------------------------

  virtual_network_subnet_id     = var.vnet_integration_subnet_id
  public_network_access_enabled = var.public_network_access_enabled
  https_only                    = var.https_only

  webdeploy_publish_basic_authentication_enabled = var.webdeploy_publish_basic_authentication_enabled

  client_certificate_enabled = var.client_certificate_enabled
  client_certificate_mode    = var.client_certificate_mode

  # --------------------------------------------------
  # APPLICATION SETTINGS
  # --------------------------------------------------

  app_settings = local.final_app_settings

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

    minimum_tls_version     = var.minimum_tls_version
    scm_minimum_tls_version = var.minimum_tls_version
    http2_enabled           = var.http2_enabled

    health_check_path                 = var.health_check_path
    health_check_eviction_time_in_min = var.health_check_path != null ? var.health_check_eviction_time_in_min : null

    ip_restriction_default_action = var.ip_restriction_default_action
    scm_use_main_ip_restriction   = true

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

  tags = local.common_tags

  lifecycle {
    precondition {
      condition     = !local.storage_uses_connection_string || var.storage_access_key != null
      error_message = "storage_access_key is required when storage_authentication_type is StorageAccountConnectionString."
    }

    precondition {
      condition = (
        !local.storage_uses_user_identity ||
        (
          var.storage_user_assigned_identity_id != null &&
          var.user_assigned_identity_client_id != null &&
          local.has_user_assigned_identity &&
          contains([for id in var.user_assigned_identity_ids : lower(id)], lower(coalesce(var.storage_user_assigned_identity_id, "x")))
        )
      )
      error_message = "UserAssignedIdentity storage requires storage_user_assigned_identity_id and user_assigned_identity_client_id, and the identity must be attached through identity_type and user_assigned_identity_ids."
    }

    precondition {
      condition     = var.storage_authentication_type != "SystemAssignedIdentity" || local.has_system_assigned_identity
      error_message = "SystemAssignedIdentity storage requires identity_type to include SystemAssigned."
    }

    precondition {
      condition     = sum(concat([0], values(var.always_ready))) <= var.maximum_instance_count
      error_message = "The total always_ready instance count cannot exceed maximum_instance_count."
    }
  }
}


# --------------------------------------------------
# REMOVE PROVIDER-INJECTED STORAGE SETTINGS (identity storage only)
# azurerm writes AzureWebJobsStorage (with an empty AccountKey) on every create
# and update of a Flex app, even for identity-based storage
# (hashicorp/terraform-provider-azurerm#29149, #29693, #33211). That value
# overrides the AzureWebJobsStorage__* identity settings and breaks the host
# and trigger scaling. The provider hides the key on read, so this step runs
# after every change to the Function App and the plan stays clean.
# Requires the Azure CLI on the Terraform runner.
# --------------------------------------------------

resource "terraform_data" "remove_injected_storage_settings" {
  count = local.injected_storage_cleanup_enabled ? 1 : 0

  input = azurerm_function_app_flex_consumption.this.id

  provisioner "local-exec" {
    command = "az functionapp config appsettings delete --ids ${self.input} --setting-names AzureWebJobsStorage DEPLOYMENT_STORAGE_CONNECTION_STRING --only-show-errors --output none"
  }

  lifecycle {
    replace_triggered_by = [azurerm_function_app_flex_consumption.this]
  }
}


# --------------------------------------------------
# MANAGED IDENTITY - RBAC ROLE ASSIGNMENTS
# --------------------------------------------------

resource "azurerm_role_assignment" "this" {
  for_each = local.has_system_assigned_identity ? var.role_assignments : {}

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  role_definition_id   = each.value.role_definition_id
  principal_id         = azurerm_function_app_flex_consumption.this.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}


# --------------------------------------------------
# DIAGNOSTIC SETTINGS
# --------------------------------------------------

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
