
output "resource_group_id" {
  value = module.resource_group.id
}

output "resource_group_name" {
  value = module.resource_group.name
}

output "vnet_id" {
  description = "Virtual Network ID"
  value       = try(module.vnet["main"].id, null)
}

output "subnet_ids" {
  description = "Subnet IDs"
  value       = try(module.vnet["main"].subnet_ids, {})
}

output "private_dns_zone_ids" {
  description = "Private DNS Zone IDs"
  value       = try(module.private_dns["main"].private_dns_zone_ids, {})
}

output "log_analytics_workspace_id" {
  value = local.log_analytics_workspace_id
}


# ==================================================
# APP SERVICE OUTPUTS
# ==================================================

output "app_service_plan_ids" {
  value = { for key, plan in module.app_service_plan : key => plan.id }
}

output "app_service_ids" {
  value = { for key, app in module.app_service : key => app.id }
}

output "app_service_hostnames" {
  value = { for key, app in module.app_service : key => app.default_hostname }
}

output "app_service_principal_ids" {
  value = { for key, app in module.app_service : key => app.principal_id }
}


# ==================================================
# LOGIC APP OUTPUTS
# ==================================================

output "logic_app_plan_ids" {
  description = "Logic App Workflow Standard Plan IDs"
  value       = { for key, plan in module.logic_app_plans : key => plan.id }
}

output "logic_app_plan_names" {
  description = "Logic App Workflow Standard Plan names"
  value       = { for key, plan in module.logic_app_plans : key => plan.name }
}

output "logic_app_plan_skus" {
  description = "Logic App Workflow Standard Plan SKUs"
  value       = { for key, plan in module.logic_app_plans : key => plan.sku_name }
}

output "logic_app_ids" {
  description = "Logic App Standard resource IDs"
  value       = { for key, app in module.logic_apps : key => app.id }
}

output "logic_app_hostnames" {
  description = "Logic App Standard default hostnames"
  value       = { for key, app in module.logic_apps : key => app.default_hostname }
}

output "logic_app_workflow_names" {
  description = "Workflow shells created per Logic App"
  value       = { for key, app in module.logic_apps : key => app.workflow_names }
}

output "logic_app_content_shares" {
  description = "Content file share per Logic App"
  value       = { for key, app in module.logic_apps : key => app.content_share_name }
}

output "logic_app_principal_ids" {
  description = "Logic App Standard system-assigned identity principal IDs"
  value       = { for key, app in module.logic_apps : key => app.principal_id }
}


# ==================================================
# PRIVATE ENDPOINT OUTPUTS
# ==================================================

output "private_endpoint_ids" {
  value = { for key, endpoint in module.private_endpoints : key => endpoint.id }
}

output "private_endpoint_ips" {
  value = { for key, endpoint in module.private_endpoints : key => endpoint.private_ip_address }
}


# ==================================================
# STORAGE ACCOUNT OUTPUTS
# ==================================================

output "storage_account_ids" {
  description = "Storage Account resource IDs"
  value       = { for key, account in module.storage_accounts : key => account.id }
}

output "storage_account_names" {
  description = "Storage Account names"
  value       = { for key, account in module.storage_accounts : key => account.name }
}

output "storage_account_blob_endpoints" {
  description = "Primary Blob endpoints"
  value       = { for key, account in module.storage_accounts : key => account.primary_blob_endpoint }
}

output "storage_account_file_endpoints" {
  description = "Primary File endpoints"
  value       = { for key, account in module.storage_accounts : key => account.primary_file_endpoint }
}

output "storage_account_queue_endpoints" {
  description = "Primary Queue endpoints"
  value       = { for key, account in module.storage_accounts : key => account.primary_queue_endpoint }
}

output "storage_account_table_endpoints" {
  description = "Primary Table endpoints"
  value       = { for key, account in module.storage_accounts : key => account.primary_table_endpoint }
}

output "storage_account_dfs_endpoints" {
  description = "Primary Data Lake endpoints"
  value       = { for key, account in module.storage_accounts : key => account.primary_dfs_endpoint }
}