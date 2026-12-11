
locals {
  os_type    = lower(var.os_type)
  is_linux   = local.os_type == "linux"
  is_windows = local.os_type == "windows"

  identity_types = [
    for identity_type in split(",", var.identity_type) :
    trimspace(identity_type)
  ]

  identity_enabled             = var.identity_type != "None"
  has_system_assigned_identity = contains(local.identity_types, "SystemAssigned")
  has_user_assigned_identity   = contains(local.identity_types, "UserAssigned")

  app_insights_settings = (
    var.application_insights_connection_string != null
    ? { APPLICATIONINSIGHTS_CONNECTION_STRING = var.application_insights_connection_string }
    : {}
  )

  final_app_settings = merge(var.app_settings, local.app_insights_settings)

  # Only one of the two resources exists; try() picks whichever is present
  web_app_id       = try(azurerm_linux_web_app.this[0].id, azurerm_windows_web_app.this[0].id)
  default_hostname = try(azurerm_linux_web_app.this[0].default_hostname, azurerm_windows_web_app.this[0].default_hostname)
  principal_id = try(
    azurerm_linux_web_app.this[0].identity[0].principal_id,
    azurerm_windows_web_app.this[0].identity[0].principal_id,
    null
  )

  common_tags = var.tags
}