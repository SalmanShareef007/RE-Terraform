
# ==================================================
# LINUX APP SERVICE
# ==================================================

resource "azurerm_linux_web_app" "this" {
  count = lower(var.os_type) == "linux" ? 1 : 0

  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id

  https_only                                     = var.https_only
  public_network_access_enabled                  = var.public_network_access_enabled
  client_affinity_enabled                        = var.client_affinity_enabled
  ftp_publish_basic_authentication_enabled       = var.ftp_publish_basic_authentication_enabled
  webdeploy_publish_basic_authentication_enabled = var.webdeploy_publish_basic_authentication_enabled

  app_settings = merge(var.app_settings, var.application_insights_connection_string != null ? { APPLICATIONINSIGHTS_CONNECTION_STRING = var.application_insights_connection_string } : {})

  virtual_network_subnet_id = var.vnet_integration_subnet_id

  dynamic "identity" {
    for_each = var.identity_type != "None" ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = contains([for value in split(",", var.identity_type) : trimspace(value)], "UserAssigned") ? var.user_assigned_identity_ids : null
    }
  }

  dynamic "sticky_settings" {
    for_each = length(var.sticky_app_setting_names) > 0 ? [1] : []

    content {
      app_setting_names = var.sticky_app_setting_names
    }
  }

  site_config {
    always_on           = var.always_on
    minimum_tls_version = var.minimum_tls_version
    ftps_state          = var.ftps_state
    http2_enabled       = var.http2_enabled

    health_check_path                 = var.health_check_path
    health_check_eviction_time_in_min = var.health_check_path != null ? var.health_check_eviction_time_in_min : null
    vnet_route_all_enabled            = var.vnet_route_all_enabled

    ip_restriction_default_action = var.ip_restriction_default_action
    scm_use_main_ip_restriction   = var.scm_use_main_ip_restriction

    dynamic "application_stack" {
      for_each = var.application_stack != null ? [var.application_stack] : []

      content {
        docker_image_name   = application_stack.value.docker_image_name
        docker_registry_url = application_stack.value.docker_registry_url
        dotnet_version      = application_stack.value.dotnet_version
        go_version          = application_stack.value.go_version
        java_server         = application_stack.value.java_server
        java_server_version = application_stack.value.java_server_version
        java_version        = application_stack.value.java_version
        node_version        = application_stack.value.node_version
        php_version         = application_stack.value.php_version
        python_version      = application_stack.value.python_version
      }
    }

    dynamic "ip_restriction" {
      for_each = var.ip_restrictions

      content {
        name                      = ip_restriction.key
        action                    = ip_restriction.value.action
        priority                  = ip_restriction.value.priority
        ip_address                = ip_restriction.value.ip_address
        service_tag               = ip_restriction.value.service_tag
        virtual_network_subnet_id = ip_restriction.value.virtual_network_subnet_id
      }
    }
  }

  tags = var.tags

  lifecycle {
    # Set by deployment pipelines, not Terraform
    ignore_changes = [app_settings["WEBSITE_RUN_FROM_PACKAGE"]]
  }
}


# ==================================================
# WINDOWS APP SERVICE
# ==================================================

resource "azurerm_windows_web_app" "this" {
  count = lower(var.os_type) == "windows" ? 1 : 0

  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id

  https_only                                     = var.https_only
  public_network_access_enabled                  = var.public_network_access_enabled
  client_affinity_enabled                        = var.client_affinity_enabled
  ftp_publish_basic_authentication_enabled       = var.ftp_publish_basic_authentication_enabled
  webdeploy_publish_basic_authentication_enabled = var.webdeploy_publish_basic_authentication_enabled

  app_settings = merge(var.app_settings, var.application_insights_connection_string != null ? { APPLICATIONINSIGHTS_CONNECTION_STRING = var.application_insights_connection_string } : {})

  virtual_network_subnet_id = var.vnet_integration_subnet_id

  dynamic "identity" {
    for_each = var.identity_type != "None" ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = contains([for value in split(",", var.identity_type) : trimspace(value)], "UserAssigned") ? var.user_assigned_identity_ids : null
    }
  }

  dynamic "sticky_settings" {
    for_each = length(var.sticky_app_setting_names) > 0 ? [1] : []

    content {
      app_setting_names = var.sticky_app_setting_names
    }
  }

  site_config {
    always_on           = var.always_on
    minimum_tls_version = var.minimum_tls_version
    ftps_state          = var.ftps_state
    http2_enabled       = var.http2_enabled

    health_check_path                 = var.health_check_path
    health_check_eviction_time_in_min = var.health_check_path != null ? var.health_check_eviction_time_in_min : null
    vnet_route_all_enabled            = var.vnet_route_all_enabled

    ip_restriction_default_action = var.ip_restriction_default_action
    scm_use_main_ip_restriction   = var.scm_use_main_ip_restriction

    dynamic "application_stack" {
      for_each = var.application_stack != null ? [var.application_stack] : []

      content {
        current_stack       = application_stack.value.current_stack
        docker_image_name   = application_stack.value.docker_image_name
        docker_registry_url = application_stack.value.docker_registry_url
        dotnet_version      = application_stack.value.dotnet_version
        java_version        = application_stack.value.java_version
        node_version        = application_stack.value.node_version
        php_version         = application_stack.value.php_version
        python              = application_stack.value.python
      }
    }

    dynamic "ip_restriction" {
      for_each = var.ip_restrictions

      content {
        name                      = ip_restriction.key
        action                    = ip_restriction.value.action
        priority                  = ip_restriction.value.priority
        ip_address                = ip_restriction.value.ip_address
        service_tag               = ip_restriction.value.service_tag
        virtual_network_subnet_id = ip_restriction.value.virtual_network_subnet_id
      }
    }
  }

  tags = var.tags

  lifecycle {
    # Set by deployment pipelines, not Terraform
    ignore_changes = [app_settings["WEBSITE_RUN_FROM_PACKAGE"]]
  }
}


# ==================================================
# MANAGED IDENTITY - RBAC ROLE ASSIGNMENTS
# ==================================================

resource "azurerm_role_assignment" "this" {
  for_each = contains([for value in split(",", var.identity_type) : trimspace(value)], "SystemAssigned") ? var.role_assignments : {}

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  role_definition_id   = each.value.role_definition_id
  principal_id         = try(azurerm_linux_web_app.this[0].identity[0].principal_id, azurerm_windows_web_app.this[0].identity[0].principal_id, null)
  principal_type       = "ServicePrincipal"
}


# ==================================================
# DIAGNOSTIC SETTINGS
# ==================================================

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.diagnostics_enabled ? 1 : 0

  name                           = var.diagnostic_setting_name
  target_resource_id             = try(azurerm_linux_web_app.this[0].id, azurerm_windows_web_app.this[0].id)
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