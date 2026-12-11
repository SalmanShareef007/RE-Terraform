
resource "azurerm_log_analytics_workspace" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  sku               = var.sku
  retention_in_days = var.retention_in_days
  daily_quota_gb    = var.daily_quota_gb


  internet_ingestion_access_type = var.internet_ingestion_access_type
  internet_query_access_type     = var.internet_query_access_type

  local_authentication_enabled    = var.local_authentication_enabled
  allow_resource_only_permissions = var.allow_resource_only_permissions


  tags = local.common_tags
}

resource "azurerm_management_lock" "this" {
  count = var.lock_level != null ? 1 : 0

  name       = "lock-${var.name}"
  scope      = azurerm_log_analytics_workspace.this.id
  lock_level = var.lock_level
  notes      = "Managed by Terraform"
}