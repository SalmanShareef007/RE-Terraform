# ==================================================
# BASIC CONFIGURATION
# ==================================================

variable "name" {
  description = "Globally unique Storage Account name (3-24 lowercase letters or numbers)"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "name must be 3-24 lowercase letters or numbers."
  }
}

variable "resource_group_name" {
  description = "Resource Group containing the Storage Account"
  type        = string
}

variable "location" {
  description = "Azure region. Must match the Function Apps that use it"
  type        = string
}

variable "account_replication_type" {
  description = "Replication type. Flex Consumption host storage supports LRS and ZRS"
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS"], var.account_replication_type)
    error_message = "account_replication_type must be LRS or ZRS."
  }
}

# ==================================================
# SECURITY
# ==================================================

variable "public_network_access" {
  description = "Public network access: Enabled, Disabled or SecuredByPerimeter. Use private endpoints (blob, queue, table) when Disabled"
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["Enabled", "Disabled", "SecuredByPerimeter"], var.public_network_access)
    error_message = "public_network_access must be Enabled, Disabled or SecuredByPerimeter."
  }
}

variable "shared_access_key_enabled" {
  description = "Allow Shared Key authorization. Keep false when Function Apps use managed identity for storage"
  type        = bool
  default     = false
}

variable "infrastructure_encryption_enabled" {
  description = "Enable infrastructure-level (double) encryption. Changing this recreates the account"
  type        = bool
  default     = false
}

variable "network_rules" {
  description = "Optional storage firewall. default_action is always Deny when set"

  type = object({
    bypass                     = optional(list(string), ["AzureServices"])
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
  })

  default = null
}

# ==================================================
# CONTAINERS
# ==================================================

variable "containers" {
  description = "Deployment package containers, one per Function App (for example app-package-<app>)"
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for name in var.containers :
      can(regex("^[a-z0-9](?:[a-z0-9]|-[a-z0-9]){2,62}$", name))
    ])
    error_message = "Container names must be 3-63 lowercase letters, numbers or single hyphens, starting and ending with a letter or number."
  }
}

# ==================================================
# BLOB DATA PROTECTION
# ==================================================

variable "blob_delete_retention_days" {
  description = "Days to retain deleted blobs. Soft delete disabled when null"
  type        = number
  default     = 7

  validation {
    condition     = var.blob_delete_retention_days == null || try(var.blob_delete_retention_days >= 1 && var.blob_delete_retention_days <= 365, false)
    error_message = "blob_delete_retention_days must be between 1 and 365."
  }
}

variable "container_delete_retention_days" {
  description = "Days to retain deleted containers. Soft delete disabled when null"
  type        = number
  default     = 7

  validation {
    condition     = var.container_delete_retention_days == null || try(var.container_delete_retention_days >= 1 && var.container_delete_retention_days <= 365, false)
    error_message = "container_delete_retention_days must be between 1 and 365."
  }
}

# ==================================================
# RBAC
# ==================================================

variable "role_assignments" {
  description = <<-EOT
    Data-plane roles on this account keyed by a static identifier, for the
    managed identities the Function Apps use for host and deployment storage.
    The defaults are the roles identity-based AzureWebJobsStorage needs.
  EOT

  type = map(object({
    principal_id   = string
    principal_type = optional(string, "ServicePrincipal")
    role_definition_names = optional(list(string), [
      "Storage Blob Data Owner",
      "Storage Queue Data Contributor",
      "Storage Table Data Contributor",
    ])
  }))

  default = {}

  validation {
    condition = alltrue([
      for principal in values(var.role_assignments) :
      contains(["ServicePrincipal", "User", "Group"], principal.principal_type)
    ])
    error_message = "principal_type must be ServicePrincipal, User or Group."
  }
}

# ==================================================
# PROTECTION
# ==================================================

variable "lock_level" {
  description = "Optional management lock: CanNotDelete or ReadOnly. No lock when null"
  type        = string
  default     = null

  validation {
    condition     = var.lock_level == null || contains(["CanNotDelete", "ReadOnly"], coalesce(var.lock_level, "x"))
    error_message = "lock_level must be null, CanNotDelete or ReadOnly."
  }
}

# ==================================================
# DIAGNOSTICS
# ==================================================

variable "diagnostics_enabled" {
  description = "Send account metrics and blob/queue/table logs to Log Analytics"
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace resource ID"
  type        = string
  default     = null
}

# ==================================================
# TAGS
# ==================================================

variable "tags" {
  description = "Tags assigned to the Storage Account"
  type        = map(string)
  default     = {}
}
