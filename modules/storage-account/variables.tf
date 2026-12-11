
# ==================================================
# STORAGE ACCOUNT - BASIC CONFIGURATION
# ==================================================

variable "name" {
  description = "Globally unique Azure Storage Account name"
  type        = string

  validation {
    condition = (
      length(var.name) >= 3 &&
      length(var.name) <= 24 &&
      can(regex("^[a-z0-9]+$", var.name))
    )
    error_message = "Storage Account name must contain 3-24 lowercase letters or numbers."
  }
}

variable "resource_group_name" {
  description = "Resource Group containing the Storage Account"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

# ==================================================
# ACCOUNT TYPE AND PERFORMANCE
# ==================================================

variable "account_kind" {
  description = "Storage Account kind"
  type        = string
  default     = "StorageV2"

  validation {
    condition = contains(
      ["StorageV2", "Storage", "BlobStorage", "FileStorage", "BlockBlobStorage"],
      var.account_kind
    )
    error_message = "Invalid Storage Account kind."
  }
}

variable "account_tier" {
  description = "Storage Account performance tier"
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "Account tier must be Standard or Premium."
  }
}

variable "account_replication_type" {
  description = "Storage Account replication type"
  type        = string
  default     = "LRS"

  validation {
    condition = contains(
      ["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"],
      var.account_replication_type
    )
    error_message = "Invalid Storage Account replication type."
  }
}

variable "access_tier" {
  description = "Blob access tier"
  type        = string
  default     = "Hot"

  validation {
    condition     = contains(["Hot", "Cool"], var.access_tier)
    error_message = "Access tier must be Hot or Cool."
  }
}

# ==================================================
# DATA LAKE CONFIGURATION
# ==================================================

variable "is_hns_enabled" {
  description = "Enable hierarchical namespace for Azure Data Lake Storage Gen2"
  type        = bool
  default     = false
}

variable "nfsv3_enabled" {
  description = "Enable NFSv3 protocol where supported"
  type        = bool
  default     = false
}

# ==================================================
# SECURITY CONFIGURATION
# ==================================================

variable "https_traffic_only_enabled" {
  description = "Allow HTTPS traffic only"
  type        = bool
  default     = true
}

variable "min_tls_version" {
  description = "Minimum TLS version"
  type        = string
  default     = "TLS1_2"

  validation {
    condition     = var.min_tls_version == "TLS1_2"
    error_message = "AzureRM Storage Account currently supports TLS1_2 for this configuration."
  }
}

variable "public_network_access" {
  description = "Public network access setting. Use private endpoints when Disabled"
  type        = string
  default     = "Disabled"

  validation {
    condition = contains(
      ["Enabled", "Disabled", "SecuredByPerimeter"],
      var.public_network_access
    )
    error_message = "Invalid public network access setting."
  }
}

variable "shared_access_key_enabled" {
  description = "Allow Shared Key authorization. Required by Logic App Standard AccessKey storage"
  type        = bool
  default     = false
}

variable "default_to_oauth_authentication" {
  description = "Default to Microsoft Entra ID authentication in the Azure portal"
  type        = bool
  default     = true
}

variable "allow_nested_items_to_be_public" {
  description = "Allow public access to nested storage items"
  type        = bool
  default     = false
}

variable "infrastructure_encryption_enabled" {
  description = "Enable infrastructure-level encryption"
  type        = bool
  default     = false
}

# ==================================================
# NETWORK SECURITY
# ==================================================

variable "network_rules" {
  description = "Optional Storage Account firewall configuration"

  type = object({
    default_action             = string
    bypass                     = optional(list(string), ["AzureServices"])
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
  })

  default = null


  validation {
    condition = (
      var.network_rules == null ||
      var.network_rules.default_action == "Deny"
    )

    error_message = "When network rules are configured, default_action must be Deny."
  }

}

# ==================================================
# BLOB SERVICE CONFIGURATION
# ==================================================

variable "blob_service_enabled" {
  description = "Enable Blob service configuration"
  type        = bool
  default     = false
}

variable "blob_containers" {
  description = "Blob containers to create"

  type = map(object({
    container_access_type = optional(string, "private")
  }))

  default = {}

  validation {
    condition = alltrue([
      for container in values(var.blob_containers) :
      contains(
        ["private", "blob", "container"],
        container.container_access_type
      )
    ])

    error_message = "Container access type must be private, blob, or container."
  }
}

variable "blob_versioning_enabled" {
  description = "Enable Blob versioning"
  type        = bool
  default     = false
}

variable "blob_delete_retention_days" {
  description = "Number of days to retain deleted blobs. Null disables soft delete."
  type        = number
  default     = null

  validation {
    condition = (
      var.blob_delete_retention_days == null ||
      (
        var.blob_delete_retention_days >= 1 &&
        var.blob_delete_retention_days <= 365
      )
    )
    error_message = "Blob delete retention must be between 1 and 365 days."
  }
}

variable "container_delete_retention_days" {
  description = "Number of days to retain deleted containers. Null disables soft delete."
  type        = number
  default     = null

  validation {
    condition = (
      var.container_delete_retention_days == null ||
      (
        var.container_delete_retention_days >= 1 &&
        var.container_delete_retention_days <= 365
      )
    )
    error_message = "Container delete retention must be between 1 and 365 days."
  }
}

# ==================================================
# AZURE FILES CONFIGURATION
# ==================================================

variable "file_shares" {
  description = "Azure Files shares to create"

  type = map(object({
    quota = number
  }))

  default = {}
}

variable "large_file_share_enabled" {
  description = "Enable large Azure Files shares"
  type        = bool
  default     = false
}

# ==================================================
# QUEUE SERVICE CONFIGURATION
# ==================================================

variable "queues" {
  description = "Storage Queues to create"
  type        = set(string)
  default     = []
}

# ==================================================
# TABLE SERVICE CONFIGURATION
# ==================================================

variable "tables" {
  description = "Storage Tables to create"
  type        = set(string)
  default     = []
}

# ==================================================
# ADDITIONAL CONFIGURATION
# ==================================================

variable "tags" {
  description = "Tags assigned to the Storage Account"
  type        = map(string)
  default     = {}
}

# ==================================================
# MANAGED IDENTITY
# ==================================================

variable "identity_type" {
  description = "Managed identity type. No identity is created when null"
  type        = string
  default     = null

  validation {
    condition = var.identity_type == null || contains(
      ["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"],
      coalesce(var.identity_type, "x")
    )
    error_message = "identity_type must be null, SystemAssigned, UserAssigned, or SystemAssigned, UserAssigned."
  }
}

variable "user_assigned_identity_ids" {
  description = "User-assigned identity resource IDs"
  type        = list(string)
  default     = []
}

# ==================================================
# PROTECTION
# ==================================================

variable "lock_level" {
  description = "Optional management lock level: CanNotDelete or ReadOnly. No lock when null"
  type        = string
  default     = null

  validation {
    condition     = var.lock_level == null || contains(["CanNotDelete", "ReadOnly"], coalesce(var.lock_level, "x"))
    error_message = "lock_level must be null, CanNotDelete or ReadOnly."
  }
}

# ==================================================
# ACCESS HARDENING
# ==================================================

variable "local_user_enabled" {
  description = "Allow storage local users (SFTP/SSH)"
  type        = bool
  default     = false
}

variable "sas_expiration_period" {
  description = "Maximum SAS validity in DD.HH:MM:SS. No SAS policy when null"
  type        = string
  default     = null

  validation {
    condition     = var.sas_expiration_period == null || can(regex("^\\d+\\.\\d{2}:\\d{2}:\\d{2}$", coalesce(var.sas_expiration_period, "0.00:00:00")))
    error_message = "sas_expiration_period must use the DD.HH:MM:SS format."
  }
}

# ==================================================
# BLOB DATA PROTECTION
# ==================================================

variable "blob_change_feed_enabled" {
  description = "Enable the blob change feed"
  type        = bool
  default     = false
}

variable "blob_last_access_time_enabled" {
  description = "Track blob last access time (needed for access-based lifecycle rules)"
  type        = bool
  default     = false
}

variable "lifecycle_rules" {
  description = "Blob lifecycle management rules keyed by rule name. Day values are optional"

  type = map(object({
    blob_types                  = optional(list(string), ["blockBlob"])
    prefix_match                = optional(list(string), [])
    tier_to_cool_after_days     = optional(number)
    tier_to_archive_after_days  = optional(number)
    delete_after_days           = optional(number)
    delete_snapshots_after_days = optional(number)
    delete_versions_after_days  = optional(number)
  }))

  default = {}
}

# ==================================================
# DIAGNOSTICS
# ==================================================

variable "diagnostics_enabled" {
  description = "Send storage metrics and blob/file/queue/table logs to Log Analytics"
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace resource ID"
  type        = string
  default     = null
}