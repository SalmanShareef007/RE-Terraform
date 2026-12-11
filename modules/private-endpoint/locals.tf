locals {
  common_tags = var.tags

  private_dns_zone_ids = distinct(var.private_dns_zone_ids)

  dns_integration_enabled = length(local.private_dns_zone_ids) > 0
}