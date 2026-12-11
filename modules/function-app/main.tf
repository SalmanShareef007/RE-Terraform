
resource "azurerm_function_app_flex_consumption" "function" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id

  storage_container_type     = "blobContainer"
  storage_container_endpoint = var.storage_container_endpoint
  storage_authentication_type = var.storage_authentication_type

  storage_access_key = var.storage_account_access_key

  runtime_name    = var.runtime_name
  runtime_version = var.runtime_version

  maximum_instance_count = var.maximum_instance_count
  instance_memory_in_mb   = var.instance_memory_in_mb

  public_network_access_enabled = var.public_network_access_enabled
  virtual_network_subnet_id     = var.virtual_network_subnet_id
  https_only                    = var.https_only

  app_settings = var.app_settings

  identity {
    type         = var.identity_type
    identity_ids = contains(["UserAssigned", "SystemAssigned, UserAssigned"], var.identity_type) ? var.user_assigned_identity_ids : null
  }

  site_config {}

  tags = var.tags
}
