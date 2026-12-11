
# Azure App Service Slot Module

## Purpose

Reusable Terraform module to provision and manage Azure App Service deployment slots.

## Features

- Linux and Windows deployment slot support.
- Association with an existing App Service.
- HTTPS-only configuration.
- Slot-specific application settings.
- System-assigned and user-assigned managed identities.
- Optional outbound VNet Integration.
- Public network access control.
- Resource tagging.

## Resources

| Terraform Resource | Purpose |
|---|---|
| azurerm_linux_web_app_slot | Linux deployment slot |
| azurerm_windows_web_app_slot | Windows deployment slot |

## Inputs

| Variable | Description |
|---|---|
| name | Deployment slot name |
| app_service_id | Parent App Service resource ID |
| os_type | Linux or Windows |
| https_only | Enforce HTTPS |
| public_network_access_enabled | Public network access |
| app_settings | Slot-specific application settings |
| identity_type | Managed identity type |
| user_assigned_identity_ids | User-assigned identity IDs |
| vnet_integration_subnet_id | Outbound VNet Integration subnet |
| tags | Resource tags |

## Outputs

| Output | Description |
|---|---|
| id | Deployment slot resource ID |
| name | Deployment slot name |
| default_hostname | Deployment slot hostname |
| identity | Managed identity information |

## Dependencies

- Existing Azure App Service.
- Existing App Service Plan through the parent App Service.
- Compatible VNet Integration subnet when enabled.

## Networking

- VNet Integration provides outbound connectivity.
- Private inbound connectivity requires an appropriate Private Endpoint configuration.
- Public access settings should be aligned with the intended access architecture.

## Security Considerations

- HTTPS is enabled by default.
- FTPS is disabled by default.
- TLS 1.2 is configured.
- Managed identities are supported.
- Sensitive application settings should use secure references such as Azure Key Vault.
- Slot-specific settings must be considered during deployment swaps.

## Deployment Considerations

Deployment slots can support staging and production deployment workflows.

Slot swaps should be planned carefully, particularly for application settings, connection strings, managed identities and network configuration.
