
# ==================================================
# APP SERVICE CONFIGURATION
# ==================================================

variable "name" {
  description = "Name of the App Service (globally unique, 2-60 characters)"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{0,58}[a-zA-Z0-9]$", var.name))
    error_message = "name must be 2-60 characters of letters, numbers and hyphens, and cannot start or end with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group"
  type        = string
}

variable "location" {
  description = "Azure region where the App Service will be deployed"
  type        = string
}

variable "service_plan_id" {
  description = "Resource ID of the existing App Service Plan"
  type        = string
}

variable "os_type" {
  description = "Operating system of the App Service. Must match the App Service Plan"
  type        = string

  validation {
    condition     = contains(["linux", "windows"], lower(var.os_type))
    error_message = "os_type must be Linux or Windows."
  }
}

variable "https_only" {
  description = "Enforce HTTPS-only access"
  type        = bool
  default     = true
}

variable "public_network_access_enabled" {
  description = "Enable or disable public network access"
  type        = bool
  default     = false
}

variable "client_affinity_enabled" {
  description = "Enable ARR client affinity (sticky sessions)"
  type        = bool
  default     = false
}

variable "ftp_publish_basic_authentication_enabled" {
  description = "Allow FTP basic authentication publishing credentials"
  type        = bool
  default     = false
}

variable "webdeploy_publish_basic_authentication_enabled" {
  description = "Allow WebDeploy/SCM basic authentication publishing credentials"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to the App Service"
  type        = map(string)
  default     = {}
}


# ==================================================
# APPLICATION CONFIGURATION
# ==================================================

variable "always_on" {
  description = "Keep the App Service continuously running"
  type        = bool
  default     = true
}

variable "minimum_tls_version" {
  description = "Minimum TLS version supported by the App Service"
  type        = string
  default     = "1.2"

  validation {
    condition     = contains(["1.2", "1.3"], var.minimum_tls_version)
    error_message = "minimum_tls_version must be 1.2 or 1.3."
  }
}

variable "ftps_state" {
  description = "FTP and FTPS access configuration"
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["AllAllowed", "FtpsOnly", "Disabled"], var.ftps_state)
    error_message = "ftps_state must be AllAllowed, FtpsOnly, or Disabled."
  }
}

variable "http2_enabled" {
  description = "Enable HTTP/2"
  type        = bool
  default     = true
}

variable "application_stack" {
  description = "Runtime stack. Linux uses python_version/go_version/java_server*; Windows uses current_stack/python"

  type = object({
    docker_image_name   = optional(string)
    docker_registry_url = optional(string)
    dotnet_version      = optional(string)
    java_version        = optional(string)
    node_version        = optional(string)
    php_version         = optional(string)

    # Linux only
    python_version      = optional(string)
    go_version          = optional(string)
    java_server         = optional(string)
    java_server_version = optional(string)

    # Windows only
    current_stack = optional(string)
    python        = optional(bool)
  })

  default = null
}

variable "app_settings" {
  description = "Application settings for the App Service"
  type        = map(string)
  default     = {}
  sensitive   = true
}

variable "sticky_app_setting_names" {
  description = "App setting names that stay with the slot during swaps"
  type        = list(string)
  default     = []
}

variable "application_insights_connection_string" {
  description = "Application Insights connection string added to app settings when set"
  type        = string
  default     = null
  sensitive   = true
}

variable "health_check_path" {
  description = "Health check path. Health checks are disabled when null"
  type        = string
  default     = null
}

variable "health_check_eviction_time_in_min" {
  description = "Minutes before an unhealthy instance is removed (2-10). Used only with health_check_path"
  type        = number
  default     = 10

  validation {
    condition     = var.health_check_eviction_time_in_min >= 2 && var.health_check_eviction_time_in_min <= 10
    error_message = "health_check_eviction_time_in_min must be between 2 and 10."
  }
}

variable "vnet_route_all_enabled" {
  description = "Route all outbound traffic through the integrated VNet"
  type        = bool
  default     = false
}

variable "ip_restriction_default_action" {
  description = "Default action for inbound traffic that matches no ip_restriction rule"
  type        = string
  default     = "Allow"

  validation {
    condition     = contains(["Allow", "Deny"], var.ip_restriction_default_action)
    error_message = "ip_restriction_default_action must be Allow or Deny."
  }
}

variable "ip_restrictions" {
  description = "Inbound access restriction rules keyed by rule name. Set exactly one of ip_address, service_tag or virtual_network_subnet_id"

  type = map(object({
    action                    = optional(string, "Allow")
    priority                  = number
    ip_address                = optional(string)
    service_tag               = optional(string)
    virtual_network_subnet_id = optional(string)
  }))

  default = {}

  validation {
    condition = alltrue([
      for rule in values(var.ip_restrictions) :
      contains(["Allow", "Deny"], rule.action) &&
      length(compact([rule.ip_address, rule.service_tag, rule.virtual_network_subnet_id])) == 1
    ])
    error_message = "Each ip_restriction needs action Allow or Deny and exactly one of ip_address, service_tag or virtual_network_subnet_id."
  }
}

variable "scm_use_main_ip_restriction" {
  description = "Apply the main ip_restrictions to the SCM (Kudu) site"
  type        = bool
  default     = true
}


# ==================================================
# MANAGED IDENTITY CONFIGURATION
# ==================================================

variable "identity_type" {
  description = "Managed identity type. Use None to disable"
  type        = string
  default     = "SystemAssigned"

  validation {
    condition = contains(
      ["None", "SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"],
      var.identity_type
    )
    error_message = "identity_type must be None, SystemAssigned, UserAssigned, or SystemAssigned, UserAssigned."
  }
}

variable "user_assigned_identity_ids" {
  description = "Resource IDs of existing user-assigned identities"
  type        = list(string)
  default     = []

  validation {
    condition = (
      !contains([for t in split(",", var.identity_type) : trimspace(t)], "UserAssigned") ||
      length(var.user_assigned_identity_ids) > 0
    )
    error_message = "At least one user-assigned identity ID is required when UserAssigned is enabled."
  }
}

variable "role_assignments" {
  description = "RBAC assignments for the system-assigned identity. Set role_definition_name or role_definition_id"

  type = map(object({
    scope                = string
    role_definition_name = optional(string)
    role_definition_id   = optional(string)
  }))

  default = {}

  validation {
    condition = alltrue([
      for ra in values(var.role_assignments) :
      (ra.role_definition_name == null) != (ra.role_definition_id == null)
    ])
    error_message = "Each role assignment must set exactly one of role_definition_name or role_definition_id."
  }

  validation {
    condition = (
      length(var.role_assignments) == 0 ||
      contains([for t in split(",", var.identity_type) : trimspace(t)], "SystemAssigned")
    )
    error_message = "role_assignments require a SystemAssigned identity."
  }
}


# ==================================================
# NETWORK CONFIGURATION
# ==================================================

variable "vnet_integration_subnet_id" {
  description = "Subnet ID for outbound VNet Integration. No integration when null"
  type        = string
  default     = null

  validation {
    condition     = length(trimspace(coalesce(var.vnet_integration_subnet_id, "unset"))) > 0
    error_message = "vnet_integration_subnet_id must not be an empty string."
  }
}


# ==================================================
# DIAGNOSTICS CONFIGURATION
# ==================================================

variable "diagnostics_enabled" {
  description = "Enable diagnostic settings. Requires log_analytics_workspace_id"
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace resource ID"
  type        = string
  default     = null
}

variable "diagnostic_setting_name" {
  description = "Name of the diagnostic setting"
  type        = string
  default     = "diag-app-service"
}

variable "log_categories" {
  description = "Diagnostic log categories to enable"
  type        = list(string)
  default     = ["AppServiceHTTPLogs", "AppServiceConsoleLogs", "AppServiceAppLogs"]
}

variable "metric_categories" {
  description = "Diagnostic metric categories to enable"
  type        = list(string)
  default     = ["AllMetrics"]
}