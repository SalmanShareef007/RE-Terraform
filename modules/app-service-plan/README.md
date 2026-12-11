
# Azure App Service Plan Module

## Purpose

Reusable Terraform module to provision and manage Azure App Service Plans.

## Features

- Linux and Windows hosting support.
- Configurable pricing SKU.
- Configurable worker count.
- Per-site scaling support.
- Availability zone balancing support.
- Resource tagging.

## Resources

| Terraform Resource | Purpose |
|---|---|
| azurerm_service_plan | Creates the Azure App Service Plan |

## Inputs

| Variable | Description |
|---|---|
| name | App Service Plan name |
| resource_group_name | Existing resource group name |
| location | Azure region |
| os_type | Linux or Windows |
| sku_name | Pricing SKU |
| worker_count | Number of workers |
| per_site_scaling_enabled | Enables per-site scaling |
| zone_balancing_enabled | Enables zone balancing |
| tags | Resource tags |

## Outputs

| Output | Description |
|---|---|
| id | App Service Plan resource ID |
| name | App Service Plan name |
| os_type | Operating system |
| sku_name | Pricing SKU |

## Dependencies

- Existing Azure Resource Group.
- Compatible App Service Plan SKU and region.
- App Service module consumes the plan ID.

## Important Notes

- Linux and Windows applications require compatible hosting plans.
- Multiple compatible Web Apps can share one App Service Plan.
- Zone balancing depends on SKU and regional availability.
- This module is intended for regular App Service hosting.
- Logic App Standard uses separate hosting resources.
