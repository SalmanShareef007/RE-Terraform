locals {
  common_tags = var.tags

  identity_types = [
    for identity_type in split(",", var.identity_type) :
    trimspace(identity_type)
  ]

  identity_enabled             = var.identity_type != "None"
  has_system_assigned_identity = contains(local.identity_types, "SystemAssigned")
  has_user_assigned_identity   = contains(local.identity_types, "UserAssigned")

  storage_uses_connection_string = var.storage_authentication_type == "StorageAccountConnectionString"
  storage_uses_user_identity     = var.storage_authentication_type == "UserAssignedIdentity"
  storage_uses_identity          = !local.storage_uses_connection_string

  # https://<account>.blob.core.windows.net/<container>
  storage_account_name = regex("^https://([a-z0-9]{3,24})\\.", var.storage_container_endpoint)[0]

  # --------------------------------------------------
  # GENERATED APP SETTINGS
  # --------------------------------------------------

  # The provider does not set identity-based host storage settings for Flex apps
  host_storage_identity_settings = local.storage_uses_identity ? merge(
    {
      AzureWebJobsStorage__accountName = local.storage_account_name
      AzureWebJobsStorage__credential  = "managedidentity"
    },
    local.storage_uses_user_identity ? {
      AzureWebJobsStorage__clientId = var.user_assigned_identity_client_id
    } : {}
  ) : {}

  application_insights_auth_settings = var.application_insights_entra_auth_enabled ? {
    APPLICATIONINSIGHTS_AUTHENTICATION_STRING = (
      var.user_assigned_identity_client_id != null
      ? "ClientId=${var.user_assigned_identity_client_id};Authorization=AAD"
      : "Authorization=AAD"
    )
  } : {}

  host_id_settings = var.host_id != null ? {
    AzureFunctionsWebHost__hostid = var.host_id
  } : {}

  final_app_settings = merge(
    var.app_settings,
    local.host_storage_identity_settings,
    local.application_insights_auth_settings,
    local.host_id_settings
  )

  # Apps sharing a storage account must have unique host IDs. Azure derives the
  # default from the first 32 characters of the app name.
  effective_host_id = coalesce(
    var.host_id,
    replace(substr(lower(var.name), 0, 32), "/-+$/", "")
  )

  injected_storage_cleanup_enabled = local.storage_uses_identity && var.remove_injected_storage_settings
}
