
# --------------------------------------------------
# LOGIC APP STANDARD
# --------------------------------------------------

resource "azurerm_logic_app_standard" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  app_service_plan_id = var.service_plan_id

  version              = var.runtime_version
  use_extension_bundle = var.use_extension_bundle
  bundle_version       = var.use_extension_bundle ? var.bundle_version : null

  # --------------------------------------------------
  # STORAGE CONFIGURATION
  # --------------------------------------------------

  storage_account_name            = local.storage_uses_access_key ? var.storage_account_name : null
  storage_account_access_key      = local.storage_uses_access_key ? var.storage_account_access_key : null
  storage_key_vault_secret_id     = local.storage_uses_key_vault ? var.storage_key_vault_secret_id : null
  key_vault_reference_identity_id = local.storage_uses_key_vault ? var.key_vault_reference_identity_id : null
  storage_account_share_name      = local.content_share_name
  vnet_content_share_enabled      = var.vnet_content_share_enabled

  # --------------------------------------------------
  # MANAGED IDENTITY
  # --------------------------------------------------

  dynamic "identity" {
    for_each = local.identity_enabled ? [1] : []

    content {
      type         = var.identity_type
      identity_ids = local.has_user_assigned_identity ? var.user_assigned_identity_ids : null
    }
  }

  # --------------------------------------------------
  # NETWORKING AND SECURITY
  # --------------------------------------------------

  virtual_network_subnet_id = var.vnet_integration_subnet_id
  public_network_access     = var.public_network_access
  https_only                = var.https_only

  ftp_publish_basic_authentication_enabled = var.ftp_publish_basic_authentication_enabled
  scm_publish_basic_authentication_enabled = var.scm_publish_basic_authentication_enabled

  # --------------------------------------------------
  # APPLICATION SETTINGS
  # --------------------------------------------------

  app_settings = local.final_app_settings

  site_config {
    always_on                = var.always_on
    ftps_state               = var.ftps_state
    min_tls_version          = var.minimum_tls_version
    http2_enabled            = var.http2_enabled
    health_check_path        = var.health_check_path
    vnet_route_all_enabled   = var.vnet_route_all_enabled
    elastic_instance_minimum = var.elastic_instance_minimum
  }

  tags = local.common_tags

  # Create: the content share layout must exist before the runtime starts.
  # Destroy: the Logic App is removed first, then open share handles are
  # closed, then the share layout is deleted.
  depends_on = [
    azurerm_storage_share_file.host_json,
    terraform_data.content_share_handle_cleanup,
  ]

  lifecycle {
    precondition {
      condition = (
        !local.storage_uses_access_key ||
        (var.storage_account_name != null && var.storage_account_access_key != null)
      )
      error_message = "storage_account_name and storage_account_access_key are required when storage_authentication_type is AccessKey."
    }

    precondition {
      condition = (
        !local.storage_uses_key_vault ||
        (var.storage_key_vault_secret_id != null && var.key_vault_reference_identity_id != null)
      )
      error_message = "storage_key_vault_secret_id and key_vault_reference_identity_id are required when storage_authentication_type is KeyVault."
    }
  }
}


# --------------------------------------------------
# MANAGED IDENTITY - RBAC ROLE ASSIGNMENTS
# --------------------------------------------------

resource "azurerm_role_assignment" "this" {
  for_each = local.has_system_assigned_identity ? var.role_assignments : {}

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  role_definition_id   = each.value.role_definition_id
  principal_id         = azurerm_logic_app_standard.this.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}


# --------------------------------------------------
# DIAGNOSTIC SETTINGS
# --------------------------------------------------

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.diagnostics_enabled ? 1 : 0

  name                           = var.diagnostic_setting_name
  target_resource_id             = azurerm_logic_app_standard.this.id
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = "Dedicated"

  dynamic "enabled_log" {
    for_each = var.log_categories

    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.metric_categories

    content {
      category = enabled_metric.value
    }
  }

  lifecycle {
    precondition {
      condition     = var.log_analytics_workspace_id != null
      error_message = "log_analytics_workspace_id is required when diagnostics_enabled is true."
    }
  }
}

# --------------------------------------------------
# CONTENT SHARE (created only when workflows are defined)
# --------------------------------------------------

resource "azurerm_storage_share" "content" {
  count = local.workflows_enabled ? 1 : 0

  name               = local.content_share_name
  storage_account_id = var.storage_account_id
  quota              = var.content_share_quota_gb

  lifecycle {
    precondition {
      condition     = var.storage_account_id != null
      error_message = "storage_account_id is required when workflows are defined."
    }
  }
}

resource "azurerm_storage_share_directory" "site" {
  count = local.workflows_enabled ? 1 : 0

  name              = "site"
  storage_share_url = azurerm_storage_share.content[0].url
}

resource "azurerm_storage_share_directory" "wwwroot" {
  count = local.workflows_enabled ? 1 : 0

  name              = "site/wwwroot"
  storage_share_url = azurerm_storage_share.content[0].url

  depends_on = [azurerm_storage_share_directory.site]
}

resource "azurerm_storage_share_file" "host_json" {
  count = local.workflows_enabled ? 1 : 0

  name              = "host.json"
  path              = "site/wwwroot"
  storage_share_url = azurerm_storage_share.content[0].url
  source_content    = local.host_json
  content_type      = "application/json"

  depends_on = [azurerm_storage_share_directory.wwwroot]

  lifecycle {
    # Deployments own the file after creation
    ignore_changes = [source_content, content_md5, content_type]
  }
}


# --------------------------------------------------
# CONTENT SHARE HANDLE CLEANUP (runs on destroy only)
# The Logic App runtime leaves SMB handles open on the content share after the
# app is deleted, so Azure Files rejects deleting "site" with
# 409 SharingViolation. Destroy order is: workflow files -> Logic App -> this
# cleanup (closes the handles) -> host.json -> site/wwwroot -> site -> share.
# Uses the Azure CLI of the Terraform runner; the input holds no secrets, so
# rotating storage keys never replaces this resource.
# --------------------------------------------------

resource "terraform_data" "content_share_handle_cleanup" {
  count = local.workflows_enabled && var.content_share_handle_cleanup_enabled ? 1 : 0

  input = {
    subscription_id      = local.storage_subscription_id
    storage_account_name = local.storage_account_name_from_id
    share_name           = local.content_share_name
  }

  depends_on = [azurerm_storage_share_file.host_json]

  provisioner "local-exec" {
    when = destroy

    # Never block a destroy (for example when the storage account was already
    # deleted outside Terraform); a failure here surfaces as the original 409
    command    = "az storage share close-handle --subscription ${self.input.subscription_id} --account-name ${self.input.storage_account_name} --name ${self.input.share_name} --path site --recursive --close-all --only-show-errors"
    on_failure = continue
  }
}


# --------------------------------------------------
# WORKFLOW SHELLS
# Empty definitions only; triggers and actions are deployed separately.
# --------------------------------------------------

resource "azurerm_storage_share_directory" "workflow" {
  for_each = local.workflow_definitions

  name              = "site/wwwroot/${each.key}"
  storage_share_url = azurerm_storage_share.content[0].url

  depends_on = [azurerm_storage_share_directory.wwwroot]
}

resource "azurerm_storage_share_file" "workflow" {
  for_each = local.workflow_definitions

  name              = "workflow.json"
  path              = azurerm_storage_share_directory.workflow[each.key].name
  storage_share_url = azurerm_storage_share.content[0].url
  content_type      = "application/json"

  source_content = jsonencode({
    definition = each.value.definition
    kind       = each.value.kind
  })

  depends_on = [azurerm_logic_app_standard.this]

  lifecycle {
    # Never overwrite workflow logic deployed after the shell was created
    ignore_changes = [source_content, content_md5, content_type]
  }
}