
output "id" {
  description = "Flex Consumption plan resource ID."
  value       = azurerm_service_plan.function_plan.id
}

output "name" {
  description = "Flex Consumption plan name."
  value       = azurerm_service_plan.function_plan.name
}
