# ==================================================
# FLEX CONSUMPTION PLAN OUTPUTS
# ==================================================

output "id" {
  description = "Flex Consumption plan resource ID"
  value       = azurerm_service_plan.this.id
}

output "name" {
  description = "Flex Consumption plan name"
  value       = azurerm_service_plan.this.name
}

output "location" {
  description = "Flex Consumption plan Azure region"
  value       = azurerm_service_plan.this.location
}

output "resource_group_name" {
  description = "Resource Group containing the plan"
  value       = azurerm_service_plan.this.resource_group_name
}

output "sku_name" {
  description = "Plan SKU (always FC1)"
  value       = azurerm_service_plan.this.sku_name
}

output "os_type" {
  description = "Plan operating system (always Linux)"
  value       = azurerm_service_plan.this.os_type
}
