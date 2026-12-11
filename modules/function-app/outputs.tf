
output "id" {
  value = azurerm_linux_function_app.function.id
}

output "name" {
  value = azurerm_linux_function_app.function.name
}

output "default_hostname" {
  value = azurerm_linux_function_app.function.default_hostname
}

output "identity_principal_id" {
  value = azurerm_linux_function_app.function.identity[0].principal_id
}
