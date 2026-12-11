
output "private_dns_zone_ids" {
  description = "Map of Private DNS Zone names to their resource IDs."
  value = {
    for key, zone in azurerm_private_dns_zone.this :
    key => zone.id
  }
}

output "private_dns_zone_names" {
  description = "Map of Private DNS Zone names."
  value = {
    for key, zone in azurerm_private_dns_zone.this :
    key => zone.name
  }
}

output "virtual_network_link_ids" {
  description = "Map of Private DNS Zone VNet Link resource IDs."
  value = merge(
    { for key, link in azurerm_private_dns_zone_virtual_network_link.this : key => link.id },
    { for key, link in azurerm_private_dns_zone_virtual_network_link.additional : key => link.id }
  )
}
