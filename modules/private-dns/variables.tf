
variable "resource_group_name" {
  description = "Name of the existing resource group for Private DNS Zones."
  type        = string
}

variable "virtual_network_id" {
  description = "Resource ID of the Virtual Network to link with the DNS Zones."
  type        = string
}

variable "additional_virtual_network_ids" {
  description = "Extra Virtual Networks (keyed by a short name) to link to every Private DNS Zone."
  type        = map(string)
  default     = {}
}

variable "private_dns_zones" {
  description = "Private DNS Zones to create and link to the Virtual Network. May be empty."
  type = map(object({
    zone_name            = string
    registration_enabled = optional(bool, false)
  }))

  validation {
    condition = (
      alltrue([
        for zone in values(var.private_dns_zones) :
        can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z]{2,}$", zone.zone_name))
      ])
    )
    error_message = "Zone names must be lowercase DNS names such as privatelink.blob.core.windows.net."
  }
}

variable "tags" {
  description = "Tags to assign to Private DNS resources."
  type        = map(string)
  default     = {}
}
