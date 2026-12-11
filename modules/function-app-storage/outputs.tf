
output "id" {
  description = "Storage Account resource ID."
  value       = azurerm_storage_account.function_storage.id
}

output "name" {
  description = "Storage Account name."
  value       = azurerm_storage_account.function_storage.name
}

output "primary_blob_endpoint" {
  description = "Primary Blob endpoint."
  value       = azurerm_storage_account.function_storage.primary_blob_endpoint
}

output "container_ids" {
  description = "Blob container resource IDs."
  value = {
    for key, container in azurerm_storage_container.function_containers :
    key => container.id
  }
}
