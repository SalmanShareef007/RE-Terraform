
# Azure Virtual Network Module

## Purpose

Reusable Terraform module to provision and manage Azure Virtual Networks and their subnets.

## Features

- Virtual Network creation.
- Configurable address spaces.
- Dynamic subnet creation using for_each.
- Service endpoint configuration.
- Subnet delegation.
- Private Endpoint network policy configuration.
- Resource tagging.

## Resources

| Terraform Resource | Purpose |
|---|---|
| azurerm_virtual_network | Creates the Virtual Network |
| azurerm_subnet | Creates dynamically configured subnets |

## Inputs

| Variable | Description |
|---|---|
| name | Virtual Network name |
| resource_group_name | Existing resource group |
| location | Azure region |
| address_space | VNet address spaces |
| subnets | Map of subnet configurations |
| tags | Resource tags |

## Outputs

| Output | Description |
|---|---|
| id | Virtual Network resource ID |
| name | Virtual Network name |
| address_space | VNet address spaces |
| subnet_ids | Map of subnet names to resource IDs |
| subnet_details | Subnet configuration details |

## Dependencies

- Existing Azure Resource Group.

## Subnet Design

### App Service Integration Subnet

Use the following delegation:

`Microsoft.Web/serverFarms`

This subnet is intended for outbound App Service VNet Integration.

### Private Endpoint Subnet

Use a separate subnet for Private Endpoints.

Configure its network policies according to the required Private Endpoint network architecture.

## Important Notes

- Subnet address ranges must fit within the VNet address space.
- Subnet address ranges must not overlap.
- App Service VNet Integration and Private Endpoints should use separate subnets.
- Subnet delegation must match the consuming Azure service.
