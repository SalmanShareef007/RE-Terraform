
locals {
  # Common resource tags
  common_tags = var.tags

  # Normalize subnet configurations
  subnet_configurations = var.subnets
}
