
# --------------------------------------------------
# APP SERVICE OUTPUTS
# --------------------------------------------------

output "id" {
  description = "Resource ID of the App Service"
  value       = local.web_app_id
}

output "name" {
  description = "Name of the App Service"
  value       = var.name
}

output "default_hostname" {
  description = "Default hostname of the App Service"
  value       = local.default_hostname
}

output "principal_id" {
  description = "Principal ID of the system-assigned managed identity (null when not enabled)"
  value       = local.principal_id
}

output "identity" {
  description = "Managed identity information of the App Service"
  value = try(
    azurerm_linux_web_app.this[0].identity,
    azurerm_windows_web_app.this[0].identity,
    []
  )
}