
# ==================================================
# PRIVATE ENDPOINT OUTPUTS
# ==================================================

output "id" {
  description = "Resource ID of the Private Endpoint"
  value       = azurerm_private_endpoint.this.id
}

output "name" {
  description = "Name of the Private Endpoint"
  value       = azurerm_private_endpoint.this.name
}

output "private_ip_address" {
  description = "Private IP address assigned to the Private Endpoint"

  value = azurerm_private_endpoint.this.private_service_connection[0].private_ip_address
}

output "network_interface_id" {
  description = "Network interface ID associated with the Private Endpoint"

  value = azurerm_private_endpoint.this.network_interface[0].id
}

output "private_dns_zone_configs" {
  description = "Private DNS zone configuration details"

  value = azurerm_private_endpoint.this.private_dns_zone_configs
}
