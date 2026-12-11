
# ==================================================
# APP SERVICE PLAN OUTPUTS
# ==================================================

output "id" {
  description = "Resource ID of the App Service Plan"
  value       = azurerm_service_plan.this.id
}

output "name" {
  description = "Name of the App Service Plan"
  value       = azurerm_service_plan.this.name
}

output "os_type" {
  description = "Operating system of the App Service Plan"
  value       = azurerm_service_plan.this.os_type
}

output "sku_name" {
  description = "Pricing SKU of the App Service Plan"
  value       = azurerm_service_plan.this.sku_name
}

output "autoscale_setting_id" {
  description = "Resource ID of the autoscale setting (null when autoscale is not configured)"
  value       = try(azurerm_monitor_autoscale_setting.this[0].id, null)
}