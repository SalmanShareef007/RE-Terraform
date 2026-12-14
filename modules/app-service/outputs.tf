
# --------------------------------------------------
# APP SERVICE OUTPUTS
# --------------------------------------------------

output "id" {
  description = "Resource ID of the App Service"
  value       = try(azurerm_linux_web_app.this[0].id, azurerm_windows_web_app.this[0].id)
}

output "name" {
  description = "Name of the App Service"
  value       = var.name
}

output "default_hostname" {
  description = "Default hostname of the App Service"
  value       = try(azurerm_linux_web_app.this[0].default_hostname, azurerm_windows_web_app.this[0].default_hostname)
}

output "principal_id" {
  description = "Principal ID of the system-assigned managed identity (null when not enabled)"
  value       = try(azurerm_linux_web_app.this[0].identity[0].principal_id, azurerm_windows_web_app.this[0].identity[0].principal_id, null)
}

output "identity" {
  description = "Managed identity information of the App Service"
  value = try(
    azurerm_linux_web_app.this[0].identity,
    azurerm_windows_web_app.this[0].identity,
    []
  )
}