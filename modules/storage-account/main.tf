
# ==================================================
# STORAGE ACCOUNT
# ==================================================

resource "azurerm_storage_account" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  # ------------------------------------------------
  # ACCOUNT CONFIGURATION
  # ------------------------------------------------

  account_kind             = var.account_kind
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type

  access_tier = contains(
    ["BlobStorage", "FileStorage", "StorageV2"],
    var.account_kind
    ) ? (
    var.account_tier == "Premium" ? "Premium" : var.access_tier
  ) : null

  is_hns_enabled = var.is_hns_enabled
  nfsv3_enabled  = var.nfsv3_enabled

  # ------------------------------------------------
  # SECURITY
  # ------------------------------------------------

  https_traffic_only_enabled        = var.https_traffic_only_enabled
  min_tls_version                   = var.min_tls_version
  public_network_access             = var.public_network_access
  shared_access_key_enabled         = var.shared_access_key_enabled
  default_to_oauth_authentication   = var.default_to_oauth_authentication
  allow_nested_items_to_be_public   = var.allow_nested_items_to_be_public
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled

  # ------------------------------------------------
  # AZURE FILES CONFIGURATION
  # ------------------------------------------------

  large_file_share_enabled = var.large_file_share_enabled

  # ------------------------------------------------
  # LOCAL USERS AND SAS
  # ------------------------------------------------

  local_user_enabled = var.local_user_enabled

  dynamic "sas_policy" {
    for_each = var.sas_expiration_period != null ? [1] : []

    content {
      expiration_period = var.sas_expiration_period
      expiration_action = "Log"
    }
  }

  # ------------------------------------------------
  # NETWORK RULES
  # ------------------------------------------------

  dynamic "network_rules" {
    for_each = var.network_rules == null ? [] : [var.network_rules]

    content {
      default_action             = network_rules.value.default_action
      bypass                     = network_rules.value.bypass
      ip_rules                   = network_rules.value.ip_rules
      virtual_network_subnet_ids = network_rules.value.virtual_network_subnet_ids
    }
  }

  # ------------------------------------------------
  # BLOB SERVICE CONFIGURATION
  # ------------------------------------------------

  dynamic "blob_properties" {
    for_each = (
      var.blob_service_enabled || length(var.blob_containers) > 0 || var.blob_versioning_enabled ||
      var.blob_change_feed_enabled || var.blob_last_access_time_enabled ||
      var.blob_delete_retention_days != null || var.container_delete_retention_days != null
    ) ? [1] : []

    content {
      versioning_enabled       = var.blob_versioning_enabled
      change_feed_enabled      = var.blob_change_feed_enabled
      last_access_time_enabled = var.blob_last_access_time_enabled

      dynamic "delete_retention_policy" {
        for_each = var.blob_delete_retention_days != null ? [
          var.blob_delete_retention_days
        ] : []

        content {
          days = delete_retention_policy.value
        }
      }

      dynamic "container_delete_retention_policy" {
        for_each = var.container_delete_retention_days != null ? [
          var.container_delete_retention_days
        ] : []

        content {
          days = container_delete_retention_policy.value
        }
      }
    }
  }

  # ------------------------------------------------
  # MANAGED IDENTITY
  # ------------------------------------------------

  dynamic "identity" {
    for_each = var.identity_type != null ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = length(var.user_assigned_identity_ids) > 0 ? var.user_assigned_identity_ids : null
    }
  }

  # ------------------------------------------------
  # TAGS
  # ------------------------------------------------

  tags = var.tags

  # ------------------------------------------------
  # CONFIGURATION VALIDATION
  # ------------------------------------------------

  lifecycle {

    # Account kind and performance tier compatibility
    precondition {
      condition = (
        contains(
          ["BlockBlobStorage", "FileStorage"],
          var.account_kind
        )
        ? var.account_tier == "Premium"
        : var.account_tier == "Standard"
      )

      error_message = "BlockBlobStorage and FileStorage require Premium. Storage, StorageV2 and BlobStorage require Standard."
    }

    # Premium replication compatibility
    precondition {
      condition = (
        var.account_tier != "Premium" ||
        contains(
          ["LRS", "ZRS"],
          var.account_replication_type
        )
      )

      error_message = "Premium Storage Accounts support LRS or ZRS replication."
    }

    # Hierarchical namespace compatibility
    precondition {
      condition = (
        !var.is_hns_enabled ||
        (
          var.account_kind == "StorageV2" &&
          var.account_tier == "Standard"
        ) ||
        (
          var.account_kind == "BlockBlobStorage" &&
          var.account_tier == "Premium"
        )
      )

      error_message = "Hierarchical namespace requires Standard StorageV2 or Premium BlockBlobStorage."
    }

    # NFSv3 compatibility
    precondition {
      condition = (
        !var.nfsv3_enabled ||
        (
          var.is_hns_enabled &&
          (
            (
              var.account_kind == "StorageV2" &&
              var.account_tier == "Standard"
            ) ||
            (
              var.account_kind == "BlockBlobStorage" &&
              var.account_tier == "Premium"
            )
          ) &&
          contains(
            ["LRS", "ZRS"],
            var.account_replication_type
          )
        )
      )

      error_message = "NFSv3 requires HNS, a supported StorageV2 or BlockBlobStorage account, and LRS or ZRS replication."
    }

    # Infrastructure encryption compatibility
    precondition {
      condition = (
        !var.infrastructure_encryption_enabled ||
        var.account_kind == "StorageV2" ||
        (
          var.account_tier == "Premium" &&
          contains(
            ["BlockBlobStorage", "FileStorage"],
            var.account_kind
          )
        )
      )

      error_message = "Infrastructure encryption is not supported with the selected account kind and tier."
    }

    # Blob service compatibility
    precondition {
      condition = (
        !(
          var.blob_service_enabled || length(var.blob_containers) > 0 || var.blob_versioning_enabled ||
          var.blob_change_feed_enabled || var.blob_last_access_time_enabled ||
          var.blob_delete_retention_days != null || var.container_delete_retention_days != null
        ) ||
        contains(
          ["StorageV2", "BlobStorage", "BlockBlobStorage"],
          var.account_kind
        )
      )

      error_message = "Blob configuration requires StorageV2, BlobStorage or BlockBlobStorage."
    }

    # Public container access requires nested public access to be allowed
    precondition {
      condition = (
        var.allow_nested_items_to_be_public ||
        alltrue([
          for container in values(var.blob_containers) :
          container.container_access_type == "private"
        ])
      )

      error_message = "Containers with blob or container access require allow_nested_items_to_be_public = true."
    }

    # Blob versioning compatibility

    precondition {
      condition = (
        !var.blob_versioning_enabled ||
        (
          var.account_kind == "StorageV2" &&
          !var.is_hns_enabled
        )
      )

      error_message = "Blob versioning requires a StorageV2 account without hierarchical namespace."
    }

    # File share compatibility
    precondition {
      condition = (
        length(var.file_shares) == 0 ||
        (
          var.account_tier == "Standard" &&
          contains(
            ["Storage", "StorageV2"],
            var.account_kind
          )
        ) ||
        (
          var.account_tier == "Premium" &&
          var.account_kind == "FileStorage"
        )
      )

      error_message = "File shares require Standard Storage or StorageV2, or Premium FileStorage."
    }

    # Large file share compatibility
    precondition {
      condition = (
        !var.large_file_share_enabled ||
        (
          var.account_tier == "Standard" &&
          contains(
            ["Storage", "StorageV2"],
            var.account_kind
          )
        ) ||
        (
          var.account_tier == "Premium" &&
          var.account_kind == "FileStorage"
        )
      )

      error_message = "Large File Shares require Standard Storage or StorageV2, or Premium FileStorage."
    }

    # Queue and Table compatibility
    precondition {
      condition = (
        (
          length(var.queues) == 0 &&
          length(var.tables) == 0
        ) ||
        (
          var.account_tier == "Standard" &&
          contains(
            ["StorageV2", "Storage"],
            var.account_kind
          )
        )
      )

      error_message = "Queues and Tables require Standard Storage or Standard StorageV2."
    }
  }
}


# ==================================================
# MANAGEMENT LOCK
# ==================================================

resource "azurerm_management_lock" "this" {
  count = var.lock_level != null ? 1 : 0

  name       = "lock-${var.name}"
  scope      = azurerm_storage_account.this.id
  lock_level = var.lock_level
  notes      = "Managed by Terraform"
}


# ==================================================
# BLOB CONTAINERS
# ==================================================

resource "azurerm_storage_container" "this" {
  for_each = var.blob_containers

  name                  = each.key
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = each.value.container_access_type
}


# ==================================================
# AZURE FILE SHARES
# ==================================================

resource "azurerm_storage_share" "this" {
  for_each = var.file_shares

  name               = each.key
  storage_account_id = azurerm_storage_account.this.id
  quota              = each.value.quota
}


# ==================================================
# STORAGE QUEUES
# ==================================================

resource "azurerm_storage_queue" "this" {
  for_each = var.queues

  name               = each.value
  storage_account_id = azurerm_storage_account.this.id
}


# ==================================================
# STORAGE TABLES
# ==================================================

resource "azurerm_storage_table" "this" {
  for_each = var.tables

  name               = each.value
  storage_account_id = azurerm_storage_account.this.id
}

# ==================================================
# LIFECYCLE MANAGEMENT POLICY
# ==================================================

resource "azurerm_storage_management_policy" "this" {
  count = length(var.lifecycle_rules) > 0 ? 1 : 0

  storage_account_id = azurerm_storage_account.this.id

  dynamic "rule" {
    for_each = var.lifecycle_rules

    content {
      name    = rule.key
      enabled = true

      filters {
        blob_types   = rule.value.blob_types
        prefix_match = rule.value.prefix_match
      }

      actions {
        base_blob {
          tier_to_cool_after_days_since_modification_greater_than    = rule.value.tier_to_cool_after_days
          tier_to_archive_after_days_since_modification_greater_than = rule.value.tier_to_archive_after_days
          delete_after_days_since_modification_greater_than          = rule.value.delete_after_days
        }

        dynamic "snapshot" {
          for_each = rule.value.delete_snapshots_after_days != null ? [rule.value.delete_snapshots_after_days] : []

          content {
            delete_after_days_since_creation_greater_than = snapshot.value
          }
        }

        dynamic "version" {
          for_each = rule.value.delete_versions_after_days != null ? [rule.value.delete_versions_after_days] : []

          content {
            delete_after_days_since_creation = version.value
          }
        }
      }
    }
  }
}


# ==================================================
# DIAGNOSTIC SETTINGS
# ==================================================

resource "azurerm_monitor_diagnostic_setting" "account" {
  count = var.diagnostics_enabled ? 1 : 0

  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_storage_account.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_metric {
    category = "Transaction"
  }

  lifecycle {
    precondition {
      condition     = var.log_analytics_workspace_id != null
      error_message = "log_analytics_workspace_id is required when diagnostics_enabled is true."
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "services" {
  for_each = var.diagnostics_enabled ? toset(compact([
    (
      var.blob_service_enabled || length(var.blob_containers) > 0 || var.blob_versioning_enabled ||
      var.blob_change_feed_enabled || var.blob_last_access_time_enabled ||
      var.blob_delete_retention_days != null || var.container_delete_retention_days != null
    ) ? "blob" : "",
    length(var.file_shares) > 0 || var.large_file_share_enabled ? "file" : "",
    length(var.queues) > 0 ? "queue" : "",
    length(var.tables) > 0 ? "table" : "",
  ])) : toset([])

  name                       = "diag-${var.name}-${each.key}"
  target_resource_id         = "${azurerm_storage_account.this.id}/${each.key}Services/default"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "StorageRead"
  }

  enabled_log {
    category = "StorageWrite"
  }

  enabled_log {
    category = "StorageDelete"
  }

  enabled_metric {
    category = "Transaction"
  }
}