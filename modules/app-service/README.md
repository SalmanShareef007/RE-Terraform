
# Azure App Service Module

## Purpose

Reusable Terraform module to provision Linux and Windows Azure App Services.

## Features

- Linux and Windows Web Apps
- Existing App Service Plan integration
- HTTPS enforcement
- Managed Identity support
- Azure RBAC role assignments
- VNet Integration for outbound connectivity
- Private inbound connectivity is configured separately using the private-endpoint module
- Azure Monitor diagnostic settings
- Resource tagging

## Inputs

| Variable | Description |
|---|---|
| name | App Service name |
| resource_group_name | Existing resource group |
| location | Azure region |
| service_plan_id | App Service Plan resource ID |
| os_type | Linux or Windows |
| identity_type | Managed Identity configuration |
| user_assigned_identity_ids | Existing identity IDs |
| vnet_integration_subnet_id | VNet Integration subnet |
| log_analytics_workspace_id | Log Analytics Workspace ID |
| tags | Resource tags |

## Outputs

- id
- name
- default_hostname
- identity
- principal_id

## Dependencies

- Existing Resource Group
- Existing App Service Plan
- Existing Virtual Network and subnets
- Existing Log Analytics Workspace

## Usage

The module is called from an environment root module.

Example (with existing plan, VNet and workspace modules):

```hcl
module "app_service" {
  source = "../../../modules/app-service"

  name                       = "app-dev-centralindia-01"
  resource_group_name        = "rg-app-dev"
  location                   = "Central India"
  service_plan_id            = module.app_service_plan.id
  os_type                    = "Linux"
  vnet_integration_subnet_id = module.vnet.subnet_ids["app-integration"]
  log_analytics_workspace_id = module.log_analytics.id

  https_only                    = true
  public_network_access_enabled = false

  tags = {
    Environment = "Dev"
    ManagedBy   = "Terraform"
  }
}
```
