# ==================================================
# FUNCTION APP STORAGE ACCOUNT
# Host storage (AzureWebJobsStorage) and Flex Consumption deployment
# packages for a group of Function Apps. One container per app.
# ==================================================

resource "azurerm_storage_account" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = var.account_replication_type
  access_tier              = "Hot"

  # ------------------------------------------------
  # SECURITY
  # ------------------------------------------------

  https_traffic_only_enabled        = true
  min_tls_version                   = "TLS1_2"
  public_network_access             = var.public_network_access
  shared_access_key_enabled         = var.shared_access_key_enabled
  default_to_oauth_authentication   = true
  allow_nested_items_to_be_public   = false
  cross_tenant_replication_enabled  = false
  local_user_enabled                = false
  sftp_enabled                      = false
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled

  # ------------------------------------------------
  # NETWORK RULES
  # ------------------------------------------------

  dynamic "network_rules" {
    for_each = var.network_rules == null ? [] : [var.network_rules]

    content {
      default_action             = "Deny"
      bypass                     = network_rules.value.bypass
      ip_rules                   = network_rules.value.ip_rules
      virtual_network_subnet_ids = network_rules.value.virtual_network_subnet_ids
    }
  }

  # ------------------------------------------------
  # BLOB DATA PROTECTION
  # ------------------------------------------------

  blob_properties {
    dynamic "delete_retention_policy" {
      for_each = var.blob_delete_retention_days != null ? [var.blob_delete_retention_days] : []

      content {
        days = delete_retention_policy.value
      }
    }

    dynamic "container_delete_retention_policy" {
      for_each = var.container_delete_retention_days != null ? [var.container_delete_retention_days] : []

      content {
        days = container_delete_retention_policy.value
      }
    }
  }

  tags = local.common_tags
}


# ==================================================
# DEPLOYMENT CONTAINERS (one per Function App)
# ==================================================

resource "azurerm_storage_container" "this" {
  for_each = var.containers

  name                  = each.value
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = "private"
}


# ==================================================
# DATA-PLANE RBAC FOR FUNCTION APP IDENTITIES
# ==================================================

resource "azurerm_role_assignment" "this" {
  for_each = local.role_assignments

  scope                = azurerm_storage_account.this.id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
  principal_type       = each.value.principal_type
}


# ==================================================
# MANAGEMENT LOCK
# ==================================================

resource "azurerm_management_lock" "this" {
  count = var.lock_level != null ? 1 : 0

  name       = "lock-${var.name}"
  scope      = azurerm_storage_account.this.id
  lock_level = var.lock_level
  notes      = "Protects shared Function App host and deployment storage"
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
  for_each = var.diagnostics_enabled ? toset(local.diagnostic_services) : toset([])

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
