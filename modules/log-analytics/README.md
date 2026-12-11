
# Azure Log Analytics Workspace Module

## Purpose

Reusable Terraform module to provision and configure an Azure Log Analytics Workspace for centralized monitoring, logging, and diagnostics.

## Features

- Log Analytics Workspace creation.
- Configurable pricing SKU.
- Configurable data retention.
- Configurable daily ingestion quota.
- Public ingestion access control.
- Public query access control.
- Resource tagging.

## Resources

| Terraform Resource | Purpose |
|---|---|
| azurerm_log_analytics_workspace | Creates the Log Analytics Workspace |

## Inputs

| Variable | Description |
|---|---|
| name | Workspace name |
| resource_group_name | Existing resource group |
| location | Azure region |
| sku | Workspace pricing tier |
| retention_in_days | Data retention period |
| daily_quota_gb | Daily ingestion limit; -1 means unlimited |
| internet_ingestion_access_type | Public ingestion access setting |
| internet_query_access_type | Public query access setting |
| tags | Resource tags |

## Outputs

| Output | Description |
|---|---|
| id | Workspace resource ID |
| name | Workspace name |
| workspace_id | Workspace ID |
| location | Workspace region |
| retention_in_days | Configured retention period |

## Dependencies

- Existing Azure Resource Group.
- Azure subscription with permission to create Log Analytics Workspaces.

## Integration

The workspace can be connected to:

- App Service diagnostic settings.
- Azure Monitor diagnostic settings.
- Application Insights.
- Other Azure resources that support diagnostic settings.

## Security Considerations

- Restrict public ingestion and query access according to organizational security requirements.
- Use private connectivity where supported and required.
- Apply appropriate retention and ingestion limits.
- Assign least-privilege access through Azure RBAC.
- Monitor ingestion volume to control operational costs.
