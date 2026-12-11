
# Azure Private Endpoint Module

## Purpose

Reusable Terraform module to provision Azure Private Endpoints and establish private connectivity to supported Azure services.

## Features

- Private Endpoint creation.
- Configurable target Azure resource.
- Configurable subresource names.
- Automatic or manual connection approval.
- Optional Private DNS Zone Group integration.
- Resource tagging.

## Resources

| Terraform Resource | Purpose |
|---|---|
| azurerm_private_endpoint | Creates the Private Endpoint |

## Inputs

| Variable | Description |
|---|---|
| name | Private Endpoint name |
| resource_group_name | Existing resource group |
| location | Azure region |
| subnet_id | Private Endpoint subnet ID |
| private_connection_resource_id | Target Azure resource ID |
| subresource_names | Target subresource names |
| is_manual_connection | Manual approval configuration |
| request_message | Optional approval request message |
| private_dns_zone_ids | Private DNS Zone resource IDs |
| tags | Resource tags |

## Outputs

| Output | Description |
|---|---|
| id | Private Endpoint resource ID |
| name | Private Endpoint name |
| private_ip_address | Assigned private IP |
| network_interface_id | Associated network interface ID |
| private_dns_zone_configs | DNS configuration details |

## Dependencies

- Existing Azure Resource Group.
- Existing Virtual Network.
- Existing Private Endpoint subnet.
- Existing target Azure resource.
- Existing Private DNS Zone when DNS integration is enabled.

## App Service Integration

For App Service Private Endpoints:

- Target subresource: `sites`
- Private DNS Zone: `privatelink.azurewebsites.net`

The Private DNS Zone and VNet link should be managed separately by the networking layer.

## Security Considerations

- Use a dedicated Private Endpoint subnet.
- Restrict access using NSGs and routing controls where appropriate.
- Keep public network access disabled on the target resource when private-only access is required.
- Ensure DNS resolution works from the intended client networks.
- Review and approve manual connection requests where applicable.
