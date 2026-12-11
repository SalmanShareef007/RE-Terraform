
# ==================================================
# APP SERVICE SLOT OUTPUTS
# ==================================================

output "id" {
  description = "Resource ID of the deployment slot"
  value       = local.slot_id
}

output "name" {
  description = "Name of the deployment slot"
  value       = var.name
}

output "default_hostname" {
  description = "Default hostname of the deployment slot"
  value       = local.default_hostname
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity (null when not enabled)"
  value       = local.principal_id
}

output "identity" {
  description = "Managed identity information of the deployment slot"
  value = try(
    azurerm_linux_web_app_slot.this[0].identity,
    azurerm_windows_web_app_slot.this[0].identity,
    []
  )
}