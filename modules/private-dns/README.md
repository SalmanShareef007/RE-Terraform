
# Azure Private DNS Module

## Purpose

Reusable Terraform module to create Azure Private DNS Zones and associate them with an existing Virtual Network.

## Features

- Multiple Private DNS Zone creation using for_each.
- Virtual Network Links for each DNS Zone.
- Configurable DNS registration.
- Resource tagging.
- Reusable DNS Zone ID outputs for Private Endpoint integration.

## Resources

| Terraform Resource | Purpose |
|---|---|
| azurerm_private_dns_zone | Creates Private DNS Zones |
| azurerm_private_dns_zone_virtual_network_link | Links DNS Zones to a Virtual Network |

## Inputs

| Variable | Description |
|---|---|
| resource_group_name | Existing resource group for DNS Zones |
| virtual_network_id | Existing Virtual Network resource ID |
| private_dns_zones | Map of DNS Zone configurations |
| tags | Resource tags |

## Outputs

| Output | Description |
|---|---|
| private_dns_zone_ids | Map of DNS Zone IDs |
| private_dns_zone_names | Map of DNS Zone names |
| virtual_network_link_ids | Map of VNet Link IDs |

## Dependencies

- Existing Azure Resource Group.
- Existing Virtual Network.
- Azure subscription permissions to create Private DNS Zones and VNet Links.

## Example Configuration

```hcl
private_dns_zones = {
  app_service = {
    zone_name = "privatelink.azurewebsites.net"
  }
}
```

## Integration

The module outputs DNS Zone IDs that can be passed into the Private Endpoint module through `private_dns_zone_ids`.

## Security Considerations

- Link DNS Zones only to the intended Virtual Networks.
- Keep automatic registration disabled unless specifically required.
- Ensure connected networks can resolve private DNS records.
- Review DNS forwarding requirements for hybrid connectivity.
