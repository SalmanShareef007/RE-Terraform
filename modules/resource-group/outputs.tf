
output "id" {
  description = "Resource ID of the Resource Group."
  value       = azurerm_resource_group.this.id
}

output "name" {
  description = "Name of the Resource Group."
  value       = azurerm_resource_group.this.name
}

output "location" {
  description = "Location of the Resource Group."
  value       = azurerm_resource_group.this.location
}

output "tags" {
  description = "Tags assigned to the Resource Group."
  value       = azurerm_resource_group.this.tags
}
