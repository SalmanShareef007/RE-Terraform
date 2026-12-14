
# ==================================================
# AZURE PRIVATE ENDPOINT
# ==================================================

resource "azurerm_private_endpoint" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.subnet_id

  custom_network_interface_name = var.custom_network_interface_name

  # ------------------------------------------------
  # PRIVATE SERVICE CONNECTION
  # ------------------------------------------------

  private_service_connection {
    name = "${var.name}-connection"

    private_connection_resource_id = var.private_connection_resource_id
    subresource_names              = var.subresource_names

    is_manual_connection = var.is_manual_connection

    request_message = var.is_manual_connection ? (
      var.request_message
    ) : null
  }

  # ------------------------------------------------
  # STATIC IP CONFIGURATION
  # ------------------------------------------------

  dynamic "ip_configuration" {
    for_each = var.ip_configurations

    content {
      name               = ip_configuration.key
      private_ip_address = ip_configuration.value.private_ip_address
      subresource_name   = ip_configuration.value.subresource_name
      member_name        = ip_configuration.value.member_name
    }
  }

  # ------------------------------------------------
  # PRIVATE DNS ZONE GROUP
  # ------------------------------------------------

  dynamic "private_dns_zone_group" {
    for_each = length(var.private_dns_zone_ids) > 0 ? [1] : []

    content {
      name                 = "default"
      private_dns_zone_ids = distinct(var.private_dns_zone_ids)
    }
  }

  tags = var.tags
}

# ==================================================
# APPLICATION SECURITY GROUP ASSOCIATIONS
# ==================================================

resource "azurerm_private_endpoint_application_security_group_association" "this" {
  for_each = toset(var.application_security_group_ids)

  private_endpoint_id           = azurerm_private_endpoint.this.id
  application_security_group_id = each.value
}