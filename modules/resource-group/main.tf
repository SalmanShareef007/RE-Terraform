
resource "azurerm_resource_group" "this" {
  name     = var.name
  location = var.location

  tags = local.common_tags
}

resource "azurerm_management_lock" "this" {
  count = var.lock_level != null ? 1 : 0

  name       = "lock-${var.name}"
  scope      = azurerm_resource_group.this.id
  lock_level = var.lock_level
  notes      = "Managed by Terraform"
}