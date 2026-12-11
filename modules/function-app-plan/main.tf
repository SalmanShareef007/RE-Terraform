
resource "azurerm_service_plan" "function_plan" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  os_type  = "Linux"
  sku_name = "FC1"

  tags = var.tags
}
