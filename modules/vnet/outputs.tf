
# ==================================================
# VIRTUAL NETWORK OUTPUTS
# ==================================================

output "id" {
  description = "Resource ID of the Virtual Network"
  value       = azurerm_virtual_network.this.id
}

output "name" {
  description = "Name of the Virtual Network"
  value       = azurerm_virtual_network.this.name
}

output "address_space" {
  description = "Address spaces of the Virtual Network"
  value       = azurerm_virtual_network.this.address_space
}


# ==================================================
# SUBNET OUTPUTS
# ==================================================

output "subnet_ids" {
  description = "Map of subnet names to their resource IDs"

  value = {
    for name, subnet in azurerm_subnet.this :
    name => subnet.id
  }
}

output "subnet_details" {
  description = "Map of subnet names to their configuration details"

  value = {
    for name, subnet in azurerm_subnet.this :
    name => {
      id               = subnet.id
      name             = subnet.name
      address_prefixes = subnet.address_prefixes

      network_security_group_id = try(azurerm_subnet_network_security_group_association.this[name].network_security_group_id, null)
      route_table_id            = try(azurerm_subnet_route_table_association.this[name].route_table_id, null)
    }
  }
}
