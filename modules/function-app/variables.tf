# --------------------------------------------------
# BASIC CONFIGURATION
# --------------------------------------------------

variable "name" {
  description = "Function App name (globally unique, 2-60 characters). Names over 32 characters need a unique host_id when the storage account is shared"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{0,58}[a-zA-Z0-9]$", var.name))
    error_message = "name must be 2-60 characters of letters, numbers and hyphens, and cannot start or end with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Resource Group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "service_plan_id" {
  description = "Flex Consumption (FC1) plan resource ID. Each Flex plan hosts one Function App"
  type        = string
}

variable "enabled" {
  description = "Whether the Function App is enabled"
  type        = bool
  default     = true
}

# --------------------------------------------------
# RUNTIME AND SCALE
# --------------------------------------------------

variable "runtime_name" {
  description = "Language runtime: python, node, dotnet-isolated, java, powershell or custom"
  type        = string

  validation {
    condition     = contains(["python", "node", "dotnet-isolated", "java", "powershell", "custom"], var.runtime_name)
    error_message = "runtime_name must be python, node, dotnet-isolated, java, powershell or custom."
  }
}

variable "runtime_version" {
  description = "Runtime version, for example 3.13 for Python. See az functionapp list-flexconsumption-runtimes"
  type        = string
}

variable "instance_memory_in_mb" {
  description = "Instance memory size in MB"
  type        = number
  default     = 2048

  validation {
    condition     = contains([512, 2048, 4096], var.instance_memory_in_mb)
    error_message = "instance_memory_in_mb must be 512, 2048 or 4096."
  }
}

variable "maximum_instance_count" {
  description = "Maximum number of instances the app can scale out to (1-1000)"
  type        = number
  default     = 100

  validation {
    condition     = var.maximum_instance_count >= 1 && var.maximum_instance_count <= 1000
    error_message = "maximum_instance_count must be between 1 and 1000."
  }
}

variable "http_concurrency" {
  description = "Concurrent HTTP executions per instance (1-1000). Azure picks a value when null"
  type        = number
  default     = null

  validation {
    condition     = var.http_concurrency == null || try(var.http_concurrency >= 1 && var.http_concurrency <= 1000, false)
    error_message = "http_concurrency must be between 1 and 1000."
  }
}

variable "always_ready" {
  description = "Always-ready instances keyed by trigger group or function, for example { http = 1 } or { \"function:MyFunc\" = 1 }"
  type        = map(number)
  default     = {}

  validation {
    condition     = alltrue([for count in values(var.always_ready) : count >= 0])
    error_message = "always_ready instance counts cannot be negative."
  }
}

# --------------------------------------------------
# HOST AND DEPLOYMENT STORAGE
# --------------------------------------------------

variable "storage_container_endpoint" {
  description = "Deployment package container URL, for example https://<account>.blob.core.windows.net/app-package-<app>. The same account is used for AzureWebJobsStorage"
  type        = string

  validation {
    condition     = can(regex("^https://[a-z0-9]{3,24}\\.blob\\.[a-z0-9.-]+/[a-z0-9-]{3,63}$", var.storage_container_endpoint))
    error_message = "storage_container_endpoint must look like https://<account>.blob.<suffix>/<container>."
  }
}

variable "storage_authentication_type" {
  description = "How the app reaches its storage account: UserAssignedIdentity, SystemAssignedIdentity or StorageAccountConnectionString"
  type        = string
  default     = "UserAssignedIdentity"

  validation {
    condition     = contains(["UserAssignedIdentity", "SystemAssignedIdentity", "StorageAccountConnectionString"], var.storage_authentication_type)
    error_message = "storage_authentication_type must be UserAssignedIdentity, SystemAssignedIdentity or StorageAccountConnectionString."
  }
}

variable "storage_user_assigned_identity_id" {
  description = "User-assigned identity resource ID used for storage (UserAssignedIdentity). Must also be in user_assigned_identity_ids"
  type        = string
  default     = null
}

variable "storage_access_key" {
  description = "Storage Account access key (StorageAccountConnectionString only)"
  type        = string
  sensitive   = true
  default     = null
}

variable "remove_injected_storage_settings" {
  description = <<-EOT
    With identity-based storage, delete the AzureWebJobsStorage and
    DEPLOYMENT_STORAGE_CONNECTION_STRING settings that the azurerm provider
    injects with an empty key. Without this the host cannot use managed
    identity. Requires the Azure CLI on the Terraform runner, signed in with
    permission to update the Function App.
  EOT
  type        = bool
  default     = true
}

variable "host_id" {
  description = "Explicit host ID (AzureFunctionsWebHost__hostid), max 32 characters. Set when apps share a storage account and their first 32 name characters collide"
  type        = string
  default     = null

  validation {
    condition     = var.host_id == null || can(regex("^[a-z0-9](?:[a-z0-9-]{0,30}[a-z0-9])?$", coalesce(var.host_id, "x")))
    error_message = "host_id must be 1-32 lowercase letters, numbers or hyphens, and cannot start or end with a hyphen."
  }
}

# --------------------------------------------------
# MANAGED IDENTITY
# --------------------------------------------------

variable "identity_type" {
  description = "Managed identity type. Use None to disable"
  type        = string
  default     = "UserAssigned"

  validation {
    condition = contains(
      ["None", "SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"],
      var.identity_type
    )
    error_message = "identity_type must be None, SystemAssigned, UserAssigned, or SystemAssigned, UserAssigned."
  }
}

variable "user_assigned_identity_ids" {
  description = "User-assigned identity resource IDs"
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

variable "user_assigned_identity_client_id" {
  description = "Client ID of the user-assigned identity used for host storage and Application Insights Entra authentication"
  type        = string
  default     = null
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

# --------------------------------------------------
# APPLICATION INSIGHTS
# --------------------------------------------------

variable "application_insights_connection_string" {
  description = "Application Insights connection string"
  type        = string
  sensitive   = true
  default     = null
}

variable "application_insights_entra_auth_enabled" {
  description = "Send telemetry with Microsoft Entra authentication. Uses user_assigned_identity_client_id when set, otherwise the system-assigned identity. The identity needs Monitoring Metrics Publisher"
  type        = bool
  default     = false
}

# --------------------------------------------------
# NETWORKING AND SECURITY
# --------------------------------------------------

variable "vnet_integration_subnet_id" {
  description = "Subnet for outbound VNet integration, delegated to Microsoft.App/environments. No integration when null"
  type        = string
  default     = null
}

variable "public_network_access_enabled" {
  description = "Allow inbound public network access. Use a private endpoint when false"
  type        = bool
  default     = false
}

variable "https_only" {
  description = "Enforce HTTPS"
  type        = bool
  default     = true
}

variable "webdeploy_publish_basic_authentication_enabled" {
  description = "Allow basic authentication publishing credentials"
  type        = bool
  default     = false
}

variable "client_certificate_enabled" {
  description = "Request client certificates on incoming requests"
  type        = bool
  default     = false
}

variable "client_certificate_mode" {
  description = "Client certificate mode: Required, Optional or OptionalInteractiveUser"
  type        = string
  default     = "Optional"

  validation {
    condition     = contains(["Required", "Optional", "OptionalInteractiveUser"], var.client_certificate_mode)
    error_message = "client_certificate_mode must be Required, Optional or OptionalInteractiveUser."
  }
}

variable "ip_restriction_default_action" {
  description = "Action for requests that match no ip_restrictions rule: Allow or Deny"
  type        = string
  default     = "Allow"

  validation {
    condition     = contains(["Allow", "Deny"], var.ip_restriction_default_action)
    error_message = "ip_restriction_default_action must be Allow or Deny."
  }
}

variable "ip_restrictions" {
  description = "Inbound access rules keyed by rule name. Set exactly one of ip_address, service_tag or virtual_network_subnet_id. The SCM site uses the same rules"

  type = map(object({
    priority                  = number
    action                    = optional(string, "Allow")
    ip_address                = optional(string)
    service_tag               = optional(string)
    virtual_network_subnet_id = optional(string)
    description               = optional(string)
  }))

  default = {}

  validation {
    condition = alltrue([
      for rule in values(var.ip_restrictions) :
      length(compact([rule.ip_address, rule.service_tag, rule.virtual_network_subnet_id])) == 1
    ])
    error_message = "Each ip_restrictions rule must set exactly one of ip_address, service_tag or virtual_network_subnet_id."
  }

  validation {
    condition     = alltrue([for rule in values(var.ip_restrictions) : contains(["Allow", "Deny"], rule.action)])
    error_message = "ip_restrictions action must be Allow or Deny."
  }
}

variable "cors" {
  description = "CORS configuration. Not configured when null"

  type = object({
    allowed_origins     = list(string)
    support_credentials = optional(bool, false)
  })

  default = null
}

# --------------------------------------------------
# APPLICATION CONFIGURATION
# --------------------------------------------------

variable "app_settings" {
  description = "Additional application settings. Storage, Application Insights and host ID settings are generated by the module"
  type        = map(string)
  sensitive   = true
  default     = {}

  validation {
    condition = length(setintersection(keys(var.app_settings), [
      # Managed by the provider or this module
      "AzureWebJobsStorage",
      "DEPLOYMENT_STORAGE_CONNECTION_STRING",
      "APPLICATIONINSIGHTS_CONNECTION_STRING",
      "APPINSIGHTS_INSTRUMENTATIONKEY",
      "WEBSITE_HEALTHCHECK_MAXPINGFAILURES",
      "AzureFunctionsWebHost__hostid",
      # Not supported on Flex Consumption
      "FUNCTIONS_WORKER_RUNTIME",
      "FUNCTIONS_EXTENSION_VERSION",
      "WEBSITE_CONTENTAZUREFILECONNECTIONSTRING",
      "WEBSITE_CONTENTSHARE",
      "WEBSITE_MAX_DYNAMIC_APPLICATION_SCALE_OUT",
    ])) == 0
    error_message = "app_settings cannot set storage, Application Insights or host ID keys managed by the module, or settings Flex Consumption does not support."
  }
}

variable "connection_strings" {
  description = "Connection strings keyed by name. type is one of APIHub, Custom, DocDb, EventHub, MySQL, NotificationHub, PostgreSQL, RedisCache, ServiceBus, SQLAzure or SQLServer"

  type = map(object({
    type  = string
    value = string
  }))

  sensitive = true
  default   = {}
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}

# --------------------------------------------------
# SITE CONFIGURATION
# --------------------------------------------------

variable "minimum_tls_version" {
  description = "Minimum TLS version for the app and SCM site"
  type        = string
  default     = "1.2"

  validation {
    condition     = contains(["1.2", "1.3"], var.minimum_tls_version)
    error_message = "minimum_tls_version must be 1.2 or 1.3."
  }
}

variable "http2_enabled" {
  description = "Enable HTTP/2"
  type        = bool
  default     = true
}

variable "health_check_path" {
  description = "Health check path. Disabled when null"
  type        = string
  default     = null
}

variable "health_check_eviction_time_in_min" {
  description = "Minutes an unhealthy instance stays before removal (2-10). Used only with health_check_path"
  type        = number
  default     = 10

  validation {
    condition     = var.health_check_eviction_time_in_min >= 2 && var.health_check_eviction_time_in_min <= 10
    error_message = "health_check_eviction_time_in_min must be between 2 and 10."
  }
}

# --------------------------------------------------
# DIAGNOSTICS
# --------------------------------------------------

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
  default     = "diag-function-app"
}

variable "log_categories" {
  description = "Diagnostic log categories to enable"
  type        = list(string)
  default     = ["FunctionAppLogs"]
}

variable "metric_categories" {
  description = "Diagnostic metric categories to enable"
  type        = list(string)
  default     = ["AllMetrics"]
}
