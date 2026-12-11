
variable "name" {
  description = "Name of the Log Analytics Workspace."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "Workspace name must not be empty."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group."
  type        = string
}

variable "location" {
  description = "Azure region where the workspace will be deployed."
  type        = string
}

variable "sku" {
  description = "Pricing SKU for the Log Analytics Workspace."
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["Free", "PerNode", "Premium", "Standalone", "Standard", "PerGB2018", "CapacityReservation"], var.sku)
    error_message = "Invalid Log Analytics SKU."
  }
}

variable "retention_in_days" {
  description = "Workspace data retention period in days."
  type        = number
  default     = 30

  validation {
    condition = (
      (var.sku == "Free" && var.retention_in_days == 7) ||
      (var.sku != "Free" && var.retention_in_days >= 30 && var.retention_in_days <= 730)
    )
    error_message = "Retention must be 7 days for the Free SKU, otherwise 30-730 days."
  }
}

variable "daily_quota_gb" {
  description = "Daily ingestion limit in GB. Use -1 for no limit."
  type        = number
  default     = -1

  validation {
    condition     = var.daily_quota_gb == -1 || var.daily_quota_gb > 0
    error_message = "Daily quota must be -1 or greater than zero."
  }
}


variable "internet_ingestion_access_type" {
  description = "Controls public network access for workspace ingestion. Use Disabled with Azure Monitor Private Link Scope."
  type        = string
  default     = "Disabled"

  validation {
    condition = contains(
      ["Enabled", "Disabled", "SecuredByPerimeter"],
      var.internet_ingestion_access_type
    )
    error_message = "Use Enabled, Disabled, or SecuredByPerimeter."
  }
}

variable "internet_query_access_type" {
  description = "Controls public network access for workspace queries. Use Disabled with Azure Monitor Private Link Scope."
  type        = string
  default     = "Disabled"

  validation {
    condition = contains(
      ["Enabled", "Disabled", "SecuredByPerimeter"],
      var.internet_query_access_type
    )
    error_message = "Use Enabled, Disabled, or SecuredByPerimeter."
  }
}

variable "local_authentication_enabled" {
  description = "Allow shared-key (workspace key) authentication. Disable to force Entra ID"
  type        = bool
  default     = false
}

variable "allow_resource_only_permissions" {
  description = "Allow resource-context access to logs"
  type        = bool
  default     = true
}

variable "lock_level" {
  description = "Optional management lock level: CanNotDelete or ReadOnly. No lock when null"
  type        = string
  default     = null

  validation {
    condition     = var.lock_level == null || contains(["CanNotDelete", "ReadOnly"], coalesce(var.lock_level, "x"))
    error_message = "lock_level must be null, CanNotDelete or ReadOnly."
  }
}

variable "tags" {
  description = "Tags to assign to the Log Analytics Workspace."
  type        = map(string)
  default     = {}
}
