
# --------------------------------------------------
# RESOURCE GROUP
# --------------------------------------------------

module "resource_group" {
  source = "../../../modules/resource-group"

  name       = var.resource_group_name
  location   = var.location
  lock_level = var.resource_group_lock_level
  tags       = local.common_tags
}


# --------------------------------------------------
# VIRTUAL NETWORK (role-based subnets from locals)
# --------------------------------------------------

module "vnet" {
  source = "../../../modules/vnet"

  for_each = var.enable_networking ? { main = true } : {}

  name                = var.vnet.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  address_space = var.vnet.address_space
  dns_servers   = var.vnet.dns_servers
  subnets       = local.vnet_subnets

  tags = local.common_tags
}

# --------------------------------------------------
# PRIVATE DNS
# --------------------------------------------------

module "private_dns" {
  source = "../../../modules/private-dns"

  for_each = var.enable_private_dns && var.enable_networking ? { main = true } : {}

  resource_group_name = module.resource_group.name
  virtual_network_id  = module.vnet["main"].id

  private_dns_zones = var.private_dns_zones

  tags = local.common_tags
}

# --------------------------------------------------
# LOG ANALYTICS (optional)
# --------------------------------------------------

module "log_analytics" {
  source   = "../../../modules/log-analytics"
  for_each = local.log_analytics_enabled ? { main = var.log_analytics } : {}

  name                = each.value.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  sku                            = each.value.sku
  retention_in_days              = each.value.retention_in_days
  daily_quota_gb                 = each.value.daily_quota_gb
  internet_ingestion_access_type = each.value.internet_ingestion_access_type
  internet_query_access_type     = each.value.internet_query_access_type
  local_authentication_enabled   = each.value.local_authentication_enabled
  lock_level                     = each.value.lock_level

  tags = local.common_tags
}


# --------------------------------------------------
# APP SERVICE PLANS
# --------------------------------------------------

module "app_service_plan" {
  source   = "../../../modules/app-service-plan"
  for_each = var.app_service_plans

  name                = each.value.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  os_type                  = each.value.os_type
  sku_name                 = each.value.sku_name
  worker_count             = each.value.worker_count
  per_site_scaling_enabled = each.value.per_site_scaling_enabled
  zone_balancing_enabled   = each.value.zone_balancing_enabled
  autoscale                = each.value.autoscale

  tags = local.common_tags
}


# --------------------------------------------------
# APP SERVICES (incremental groups + manual entries)
# --------------------------------------------------

module "app_service" {
  source   = "../../../modules/app-service"
  for_each = local.app_services

  name                = each.value.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  service_plan_id     = module.app_service_plan[each.value.plan_key].id

  os_type                       = each.value.os_type
  https_only                    = true
  public_network_access_enabled = each.value.public_network_access_enabled
  always_on                     = var.app_service_settings.always_on
  minimum_tls_version           = var.app_service_settings.minimum_tls_version
  ftps_state                    = var.app_service_settings.ftps_state
  http2_enabled                 = var.app_service_settings.http2_enabled

  application_stack        = each.value.application_stack
  health_check_path        = each.value.health_check_path
  app_settings             = each.value.app_settings
  sticky_app_setting_names = each.value.sticky_app_setting_names

  identity_type    = "SystemAssigned"
  role_assignments = each.value.role_assignments

  vnet_integration_subnet_id = each.value.vnet_integration_subnet_key == null ? null : try(module.vnet["main"].subnet_ids[each.value.vnet_integration_subnet_key], null)
  vnet_route_all_enabled     = each.value.vnet_integration_subnet_key != null && each.value.vnet_route_all_enabled

  diagnostics_enabled        = local.log_analytics_enabled
  log_analytics_workspace_id = local.log_analytics_workspace_id
  diagnostic_setting_name    = var.app_service_settings.diagnostic_setting_name
  log_categories             = var.app_service_settings.log_categories
  metric_categories          = var.app_service_settings.metric_categories

  tags = local.common_tags
}


# --------------------------------------------------
# LOGIC APP WORKFLOW STANDARD PLANS
# --------------------------------------------------

module "logic_app_plans" {
  source   = "../../../modules/app-service-plan"
  for_each = var.logic_app_plans

  name                = each.value.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  os_type                      = "windows"
  sku_name                     = each.value.sku_name
  worker_count                 = each.value.worker_count
  maximum_elastic_worker_count = each.value.maximum_elastic_worker_count
  per_site_scaling_enabled     = each.value.per_site_scaling_enabled
  zone_balancing_enabled       = each.value.zone_balancing_enabled

  tags = merge(local.common_tags, {
    Team     = each.value.team
    Workload = "LogicApp"
  })
}


# --------------------------------------------------
# LOGIC APP STANDARD INSTANCES (with workflow shells)
# --------------------------------------------------

module "logic_apps" {
  source   = "../../../modules/logic-app"
  for_each = local.logic_apps

  name                = each.value.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  service_plan_id     = module.logic_app_plans[each.value.plan_key].id

  # Storage (AccessKey reads name and key from the storage_accounts module)
  storage_authentication_type     = each.value.storage_authentication_type
  storage_account_id              = try(module.storage_accounts[each.value.storage_account_key].id, null)
  storage_account_name            = try(module.storage_accounts[each.value.storage_account_key].name, null)
  storage_account_access_key      = try(module.storage_accounts[each.value.storage_account_key].primary_access_key, null)
  storage_key_vault_secret_id     = each.value.storage_key_vault_secret_id
  key_vault_reference_identity_id = each.value.key_vault_reference_identity_id
  vnet_content_share_enabled      = each.value.vnet_content_share_enabled

  workflows = each.value.workflows

  identity_type              = each.value.identity_type
  user_assigned_identity_ids = each.value.user_assigned_identity_ids
  role_assignments           = each.value.role_assignments

  application_insights_connection_string = each.value.application_insights_connection_string

  vnet_integration_subnet_id = each.value.vnet_integration_subnet_key == null ? null : try(module.vnet["main"].subnet_ids[each.value.vnet_integration_subnet_key], null)
  vnet_route_all_enabled     = each.value.vnet_integration_subnet_key != null && each.value.vnet_route_all_enabled
  public_network_access      = each.value.public_network_access
  https_only                 = each.value.https_only

  app_settings = each.value.app_settings

  diagnostics_enabled        = each.value.diagnostics_enabled && local.log_analytics_enabled
  log_analytics_workspace_id = local.log_analytics_workspace_id

  tags = merge(local.common_tags, {
    Team     = each.value.team
    Workload = "LogicApp"
  })
}


# --------------------------------------------------
# STORAGE ACCOUNTS
# --------------------------------------------------

module "storage_accounts" {
  source   = "../../../modules/storage-account"
  for_each = var.storage_accounts

  name                = each.value.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  account_kind             = each.value.account_kind
  account_tier             = each.value.account_tier
  account_replication_type = each.value.account_replication_type
  access_tier              = each.value.access_tier

  is_hns_enabled = each.value.is_hns_enabled
  nfsv3_enabled  = each.value.nfsv3_enabled

  https_traffic_only_enabled        = each.value.https_traffic_only_enabled
  min_tls_version                   = each.value.min_tls_version
  public_network_access             = each.value.public_network_access
  shared_access_key_enabled         = each.value.shared_access_key_enabled
  default_to_oauth_authentication   = each.value.default_to_oauth_authentication
  allow_nested_items_to_be_public   = each.value.allow_nested_items_to_be_public
  infrastructure_encryption_enabled = each.value.infrastructure_encryption_enabled
  local_user_enabled                = each.value.local_user_enabled
  sas_expiration_period             = each.value.sas_expiration_period
  lock_level                        = each.value.lock_level

  identity_type              = each.value.identity_type
  user_assigned_identity_ids = each.value.user_assigned_identity_ids

  large_file_share_enabled = each.value.large_file_share_enabled

  network_rules = each.value.network_rules

  blob_service_enabled            = each.value.blob_service_enabled
  blob_containers                 = each.value.blob_containers
  blob_versioning_enabled         = each.value.blob_versioning_enabled
  blob_change_feed_enabled        = each.value.blob_change_feed_enabled
  blob_last_access_time_enabled   = each.value.blob_last_access_time_enabled
  blob_delete_retention_days      = each.value.blob_delete_retention_days
  container_delete_retention_days = each.value.container_delete_retention_days
  lifecycle_rules                 = each.value.lifecycle_rules

  file_shares = each.value.file_shares
  queues      = each.value.queues
  tables      = each.value.tables

  diagnostics_enabled        = each.value.diagnostics_enabled && local.log_analytics_enabled
  log_analytics_workspace_id = local.log_analytics_workspace_id

  tags = merge(local.common_tags, each.value.tags, {
    Workload = lookup(each.value.tags, "Workload", "Storage")
  })
}


# --------------------------------------------------
# PRIVATE ENDPOINTS (generated + manual)
# --------------------------------------------------

module "private_endpoints" {
  source = "../../../modules/private-endpoint"
  # for_each = local.private_endpoints
  for_each            = var.enable_private_endpoints && var.enable_networking ? local.private_endpoints : {}
  name                = each.value.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  # subnet_id = module.vnet.subnet_ids[each.value.subnet_key]
  subnet_id = module.vnet["main"].subnet_ids[each.value.subnet_key]

  private_connection_resource_id = each.value.resource_id
  subresource_names              = each.value.subresource_names
  is_manual_connection           = false

  # private_dns_zone_ids = each.value.private_dns_zone_key == null ? [] : [module.private_dns.private_dns_zone_ids[each.value.private_dns_zone_key]]
  private_dns_zone_ids = each.value.private_dns_zone_key == null ? [] : try([module.private_dns["main"].private_dns_zone_ids[each.value.private_dns_zone_key]], [])

  tags = local.common_tags
}