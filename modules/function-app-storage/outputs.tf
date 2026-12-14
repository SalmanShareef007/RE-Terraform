# ==================================================
# FUNCTION APP STORAGE OUTPUTS
# ==================================================

output "id" {
  description = "Storage Account resource ID"
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Storage Account name"
  value       = azurerm_storage_account.this.name
}

output "primary_blob_endpoint" {
  description = "Primary Blob endpoint"
  value       = azurerm_storage_account.this.primary_blob_endpoint
}

output "primary_queue_endpoint" {
  description = "Primary Queue endpoint"
  value       = azurerm_storage_account.this.primary_queue_endpoint
}

output "primary_table_endpoint" {
  description = "Primary Table endpoint"
  value       = azurerm_storage_account.this.primary_table_endpoint
}

output "container_ids" {
  description = "Deployment container resource IDs keyed by container name"
  value       = { for name, container in azurerm_storage_container.this : name => container.id }
}

output "container_endpoints" {
  description = "Deployment container URLs keyed by container name. Pass to the function-app module's storage_container_endpoint"
  value       = { for name in var.containers : name => "${azurerm_storage_account.this.primary_blob_endpoint}${name}" }
}

output "role_assignment_ids" {
  description = "Role assignment IDs keyed by <principal key>|<role>"
  value       = { for key, assignment in azurerm_role_assignment.this : key => assignment.id }
}
