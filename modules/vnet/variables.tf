
# ==================================================
# VIRTUAL NETWORK CONFIGURATION
# ==================================================

variable "name" {
  description = "Name of the Virtual Network"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing resource group"
  type        = string
}

variable "location" {
  description = "Azure region for the Virtual Network"
  type        = string
}

variable "address_space" {
  description = "Address spaces assigned to the Virtual Network"
  type        = list(string)

  validation {
    condition     = length(var.address_space) > 0
    error_message = "At least one address space must be provided."
  }
}

# ==================================================
# SUBNET CONFIGURATION
# ==================================================

variable "dns_servers" {
  description = "Custom DNS servers for the Virtual Network. Azure-provided DNS is used when empty"
  type        = list(string)
  default     = []
}

# ==================================================
# SUBNET CONFIGURATION
# ==================================================

variable "subnets" {
  description = "Map of subnet configurations"

  type = map(object({
    name             = optional(string)
    address_prefixes = list(string)

    network_security_group_id = optional(string)
    route_table_id            = optional(string)

    service_endpoints = optional(
      list(string),
      []
    )

    delegation = optional(object({
      name = string

      service_delegation = object({
        name    = string
        actions = list(string)
      })
    }))

    private_endpoint_network_policies = optional(string, "Disabled")

    # null keeps the Azure default
    default_outbound_access_enabled = optional(bool)
  }))

  validation {
    condition = (
      length(var.subnets) > 0 &&
      alltrue([
        for subnet in values(var.subnets) :
        length(subnet.address_prefixes) > 0
      ])
    )

    error_message = "At least one subnet must be provided, and each subnet must have an address prefix."
  }

  validation {
    condition = alltrue([
      for subnet in values(var.subnets) :
      contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], subnet.private_endpoint_network_policies)
    ])
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled."
  }
}

# ==================================================
# TAGS
# ==================================================

variable "tags" {
  description = "Tags applied to the Virtual Network and subnets"
  type        = map(string)
  default     = {}
}
