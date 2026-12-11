
resource "azurerm_storage_account" "function_storage" {
  name                     = var.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = var.account_tier
  account_replication_type = var.replication_type
  account_kind             = "StorageV2"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  public_network_access_enabled   = false
  shared_access_key_enabled       = false
  default_to_oauth_authentication = true

  tags = var.tags
}

resource "azurerm_storage_container" "function_containers" {
  for_each = var.containers

  name                  = each.value
  storage_account_id    = azurerm_storage_account.function_storage.id
  container_access_type = "private"
}
