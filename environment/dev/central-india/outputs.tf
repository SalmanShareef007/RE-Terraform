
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
# MANAGED IDENTITY OUTPUTS
# ==================================================

output "managed_identity_ids" {
  description = "User-assigned managed identity resource IDs"
  value       = { for key, identity in module.managed_identities : key => identity.id }
}

output "managed_identity_client_ids" {
  description = "User-assigned managed identity client IDs"
  value       = { for key, identity in module.managed_identities : key => identity.client_id }
}


# ==================================================
# FUNCTION APP OUTPUTS
# ==================================================

output "function_app_storage_account_ids" {
  description = "Function App storage account resource IDs"
  value       = { for key, account in module.function_app_storage : key => account.id }
}

output "function_app_plan_ids" {
  description = "Flex Consumption plan IDs keyed by Function App key"
  value       = { for key, plan in module.function_app_plans : key => plan.id }
}

output "function_app_ids" {
  description = "Function App resource IDs"
  value       = { for key, app in module.function_apps : key => app.id }
}

output "function_app_hostnames" {
  description = "Function App default hostnames (resolved privately through privatelink.azurewebsites.net)"
  value       = { for key, app in module.function_apps : key => app.default_hostname }
}

output "function_app_host_ids" {
  description = "Effective Functions host IDs. Unique per storage account"
  value       = { for key, app in module.function_apps : key => app.host_id }

  precondition {
    condition = alltrue([
      for storage_key in keys(var.function_app_storage_accounts) :
      length(distinct([
        for key, app in var.function_apps : module.function_apps[key].host_id
        if app.storage_key == storage_key
      ])) == length([for app in values(var.function_apps) : app if app.storage_key == storage_key])
    ])
    error_message = "Two Function Apps on the same storage account share a host ID (first 32 name characters). Set host_id on one of them."
  }
}


# ==================================================
# APP SERVICE OUTPUTS
# ==================================================

output "app_service_plan_ids" {
  description = "App Service plan IDs"
  value       = { for key, plan in module.app_service_plans : key => plan.id }
}

output "app_service_ids" {
  description = "App Service resource IDs"
  value       = { for key, app in module.app_services : key => app.id }
}

output "app_service_hostnames" {
  description = "App Service default hostnames (resolved privately through privatelink.azurewebsites.net)"
  value       = { for key, app in module.app_services : key => app.default_hostname }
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
  value = merge(
    { for key, endpoint in module.private_endpoints : key => endpoint.id },
    { for key, endpoint in module.function_app_private_endpoints : "fn-${key}" => endpoint.id },
    { for key, endpoint in module.function_app_storage_private_endpoints : "fnst-${key}" => endpoint.id },
    { for key, endpoint in module.app_service_private_endpoints : "app-${key}" => endpoint.id }
  )
}

output "private_endpoint_ips" {
  value = merge(
    { for key, endpoint in module.private_endpoints : key => endpoint.private_ip_address },
    { for key, endpoint in module.function_app_private_endpoints : "fn-${key}" => endpoint.private_ip_address },
    { for key, endpoint in module.function_app_storage_private_endpoints : "fnst-${key}" => endpoint.private_ip_address },
    { for key, endpoint in module.app_service_private_endpoints : "app-${key}" => endpoint.private_ip_address }
  )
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