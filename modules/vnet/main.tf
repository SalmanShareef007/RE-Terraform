
# ==================================================
# AZURE VIRTUAL NETWORK
# ==================================================

resource "azurerm_virtual_network" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = var.address_space
  dns_servers         = length(var.dns_servers) > 0 ? var.dns_servers : null

  tags = local.common_tags
}


# ==================================================
# AZURE VIRTUAL NETWORK SUBNETS
# ==================================================

resource "azurerm_subnet" "this" {
  for_each = local.subnet_configurations

  name                 = coalesce(each.value.name, each.key)
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = each.value.address_prefixes

  dynamic "service_endpoint" {
    for_each = each.value.service_endpoints

    content {
      service = service_endpoint.value
    }
  }


  private_endpoint_network_policies = each.value.private_endpoint_network_policies
  default_outbound_access_enabled   = each.value.default_outbound_access_enabled

  dynamic "delegation" {
    for_each = each.value.delegation != null ? [
      each.value.delegation
    ] : []

    content {
      name = delegation.value.name

      service_delegation {
        name    = delegation.value.service_delegation.name
        actions = delegation.value.service_delegation.actions
      }
    }
  }
}

# ==================================================
# SUBNET ASSOCIATIONS
# ==================================================

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = {
    for key, subnet in local.subnet_configurations :
    key => subnet.network_security_group_id
    if subnet.network_security_group_id != null
  }

  subnet_id                 = azurerm_subnet.this[each.key].id
  network_security_group_id = each.value
}

resource "azurerm_subnet_route_table_association" "this" {
  for_each = {
    for key, subnet in local.subnet_configurations :
    key => subnet.route_table_id
    if subnet.route_table_id != null
  }

  subnet_id      = azurerm_subnet.this[each.key].id
  route_table_id = each.value
}