# ==================================================
# FLEX CONSUMPTION PLAN (FC1)
# A Flex Consumption plan hosts exactly one Function App.
# ==================================================

resource "azurerm_service_plan" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  os_type  = "Linux"
  sku_name = "FC1"

  zone_balancing_enabled = var.zone_balancing_enabled

  tags = local.common_tags
}
