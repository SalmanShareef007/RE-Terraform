# --------------------------------------------------
# FUNCTION APP OUTPUTS
# --------------------------------------------------

output "id" {
  description = "Function App resource ID"
  value       = azurerm_function_app_flex_consumption.this.id
}

output "name" {
  description = "Function App name"
  value       = azurerm_function_app_flex_consumption.this.name
}

output "location" {
  description = "Function App Azure region"
  value       = azurerm_function_app_flex_consumption.this.location
}

output "resource_group_name" {
  description = "Resource Group containing the Function App"
  value       = azurerm_function_app_flex_consumption.this.resource_group_name
}

output "default_hostname" {
  description = "Default hostname of the Function App"
  value       = azurerm_function_app_flex_consumption.this.default_hostname
}

output "identity" {
  description = "Managed Identity details"
  value       = azurerm_function_app_flex_consumption.this.identity
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity (null when not enabled)"
  value       = try(azurerm_function_app_flex_consumption.this.identity[0].principal_id, null)
}

output "outbound_ip_addresses" {
  description = "Outbound IP addresses of the Function App"
  value       = azurerm_function_app_flex_consumption.this.outbound_ip_address_list
}

output "possible_outbound_ip_addresses" {
  description = "Possible outbound IP addresses of the Function App"
  value       = azurerm_function_app_flex_consumption.this.possible_outbound_ip_address_list
}

output "host_id" {
  description = "Effective Functions host ID (first 32 name characters unless host_id is set). Must be unique per storage account"
  value       = coalesce(var.host_id, replace(substr(lower(var.name), 0, 32), "/-+$/", ""))
}

output "storage_account_name" {
  description = "Storage Account used for host and deployment storage"
  value       = regex("^https://([a-z0-9]{3,24})\\.", var.storage_container_endpoint)[0]
}
