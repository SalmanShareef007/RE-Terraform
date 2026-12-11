
# Azure Resource Group Module

## Purpose

Reusable Terraform module to create and manage Azure Resource Groups.

## Features

- Resource Group creation.
- Configurable Azure region.
- Common resource tagging.
- Resource Group ID and name outputs.

## Resources

| Terraform Resource | Purpose |
|---|---|
| azurerm_resource_group | Creates the Azure Resource Group |

## Inputs

| Variable | Description |
|---|---|
| name | Resource Group name |
| location | Azure region |
| tags | Resource tags |

## Outputs

| Output | Description |
|---|---|
| id | Resource Group resource ID |
| name | Resource Group name |
| location | Resource Group location |
| tags | Resource Group tags |

## Dependencies

- Azure subscription.
- Azure authentication.
- Permission to create Resource Groups.

## Integration

Other Terraform modules consume the Resource Group name or ID through module outputs.

## Security Considerations

- Apply consistent resource tags.
- Follow organizational naming conventions.
- Assign least-privilege access through Azure RBAC.
