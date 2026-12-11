
# ==================================================
# STORAGE ACCOUNT OUTPUTS
# ==================================================

output "id" {
  description = "Storage Account resource ID"
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Storage Account name"
  value       = azurerm_storage_account.this.name
}

output "resource_group_name" {
  description = "Resource Group containing the Storage Account"
  value       = azurerm_storage_account.this.resource_group_name
}

output "location" {
  description = "Storage Account Azure region"
  value       = azurerm_storage_account.this.location
}

# ==================================================
# ACCOUNT CONFIGURATION
# ==================================================

output "account_kind" {
  description = "Storage Account kind"
  value       = azurerm_storage_account.this.account_kind
}

output "account_tier" {
  description = "Storage Account performance tier"
  value       = azurerm_storage_account.this.account_tier
}

output "account_replication_type" {
  description = "Storage Account replication type"
  value       = azurerm_storage_account.this.account_replication_type
}

# ==================================================
# STORAGE ENDPOINTS
# ==================================================

output "primary_blob_endpoint" {
  description = "Primary Blob endpoint"
  value       = azurerm_storage_account.this.primary_blob_endpoint
}

output "primary_file_endpoint" {
  description = "Primary File endpoint"
  value       = azurerm_storage_account.this.primary_file_endpoint
}

output "primary_queue_endpoint" {
  description = "Primary Queue endpoint"
  value       = azurerm_storage_account.this.primary_queue_endpoint
}

output "primary_table_endpoint" {
  description = "Primary Table endpoint"
  value       = azurerm_storage_account.this.primary_table_endpoint
}

output "primary_dfs_endpoint" {
  description = "Primary Data Lake endpoint"
  value       = azurerm_storage_account.this.primary_dfs_endpoint
}

# ==================================================
# DATA SERVICE OUTPUTS
# ==================================================

output "blob_container_ids" {
  description = "Blob container resource IDs"

  value = {
    for key, container in azurerm_storage_container.this :
    key => container.id
  }
}

output "file_share_ids" {
  description = "Azure File Share resource IDs"

  value = {
    for key, share in azurerm_storage_share.this :
    key => share.id
  }
}

output "queue_ids" {
  description = "Storage Queue resource IDs"

  value = {
    for key, queue in azurerm_storage_queue.this :
    key => queue.id
  }
}

output "table_ids" {
  description = "Storage Table resource IDs"

  value = {
    for key, table in azurerm_storage_table.this :
    key => table.id
  }
}

output "identity" {
  description = "Managed identity details (null when no identity is configured)"
  value       = try(azurerm_storage_account.this.identity[0], null)
}

output "primary_access_key" {
  description = "Primary access key (null when shared key access is disabled)"
  value       = var.shared_access_key_enabled ? azurerm_storage_account.this.primary_access_key : null
  sensitive   = true
}