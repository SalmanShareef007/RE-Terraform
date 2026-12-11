
resource "azurerm_private_dns_zone" "this" {
  for_each = local.dns_zone_configurations

  name                = each.value.zone_name
  resource_group_name = var.resource_group_name

  tags = local.common_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = local.dns_zone_configurations

  name                 = "${each.key}-vnet-link"
  private_dns_zone_id  = azurerm_private_dns_zone.this[each.key].id
  virtual_network_id   = var.virtual_network_id
  registration_enabled = each.value.registration_enabled

  tags = local.common_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "additional" {
  for_each = {
    for pair in setproduct(keys(local.dns_zone_configurations), keys(var.additional_virtual_network_ids)) :
    "${pair[0]}-${pair[1]}" => {
      zone_key = pair[0]
      vnet_id  = var.additional_virtual_network_ids[pair[1]]
    }
  }

  name                 = "${each.key}-vnet-link"
  private_dns_zone_id  = azurerm_private_dns_zone.this[each.value.zone_key].id
  virtual_network_id   = each.value.vnet_id
  registration_enabled = false

  tags = local.common_tags
}