
locals {
  common_tags = var.tags

  identity_types = [
    for identity_type in split(",", var.identity_type) :
    trimspace(identity_type)
  ]

  identity_enabled             = var.identity_type != "None"
  has_system_assigned_identity = contains(local.identity_types, "SystemAssigned")
  has_user_assigned_identity   = contains(local.identity_types, "UserAssigned")

  storage_uses_access_key = var.storage_authentication_type == "AccessKey"
  storage_uses_key_vault  = var.storage_authentication_type == "KeyVault"

  application_insights_settings = (
    var.application_insights_connection_string != null
    ? { APPLICATIONINSIGHTS_CONNECTION_STRING = var.application_insights_connection_string }
    : {}
  )

  final_app_settings = merge(
    var.app_settings,
    local.application_insights_settings
  )

  # --------------------------------------------------
  # WORKFLOW SHELLS
  # --------------------------------------------------

  workflows_enabled = length(var.workflows) > 0

  # /subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Storage/storageAccounts/<name>
  storage_account_id_parts     = var.storage_account_id == null ? [] : split("/", var.storage_account_id)
  storage_subscription_id      = try(local.storage_account_id_parts[2], null)
  storage_account_name_from_id = try(local.storage_account_id_parts[8], null)

  # An explicit share is needed so the workflow files can be written before the app starts
  content_share_name = (
    var.storage_account_share_name != null
    ? var.storage_account_share_name
    : (local.workflows_enabled ? lower(var.name) : null)
  )

  # Keyed by workflow name so each folder is unique
  workflow_definitions = {
    for key, workflow in var.workflows :
    coalesce(workflow.name, key) => {
      kind = workflow.kind

      definition = {
        "$schema"      = "https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#"
        contentVersion = "1.0.0.0"
        triggers       = {}
        actions        = {}
        outputs        = {}
      }
    }
  }

  host_json = jsonencode({
    version = "2.0"
    extensionBundle = {
      id      = "Microsoft.Azure.Functions.ExtensionBundle.Workflows"
      version = var.bundle_version
    }
  })
}