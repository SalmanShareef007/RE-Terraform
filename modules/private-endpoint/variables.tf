
# ==================================================
# PRIVATE ENDPOINT CONFIGURATION
# ==================================================

variable "name" {
  description = "Name of the Private Endpoint"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing resource group"
  type        = string
}

variable "location" {
  description = "Azure region for the Private Endpoint"
  type        = string
}

variable "subnet_id" {
  description = "Resource ID of the subnet used by the Private Endpoint"
  type        = string
}

# ==================================================
# PRIVATE SERVICE CONNECTION
# ==================================================

variable "private_connection_resource_id" {
  description = "Resource ID of the Azure resource to connect privately"
  type        = string
}

variable "subresource_names" {
  description = "Subresource names for the Private Link connection"
  type        = list(string)

  validation {
    condition     = length(var.subresource_names) > 0
    error_message = "At least one subresource name must be provided."
  }
}

variable "is_manual_connection" {
  description = "Whether the Private Link connection requires manual approval"
  type        = bool
  default     = false
}

variable "request_message" {
  description = "Connection request message, used only for manual approval"
  type        = string
  default     = null

  validation {
    condition     = var.request_message == null || length(coalesce(var.request_message, "x")) <= 140
    error_message = "request_message must be 140 characters or fewer."
  }
}

# ==================================================
# PRIVATE DNS CONFIGURATION
# ==================================================

variable "private_dns_zone_ids" {
  description = "Private DNS Zone resource IDs associated with the endpoint"
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for id in var.private_dns_zone_ids :
      length(trimspace(id)) > 0
    ])

    error_message = "Private DNS Zone IDs cannot contain empty values."
  }
}

# ==================================================
# NETWORK INTERFACE
# ==================================================

variable "custom_network_interface_name" {
  description = "Custom name for the endpoint network interface. Azure generates one when null"
  type        = string
  default     = null
}

variable "ip_configurations" {
  description = "Static private IPs keyed by configuration name. Dynamic allocation when empty"

  type = map(object({
    private_ip_address = string
    subresource_name   = optional(string)
    member_name        = optional(string)
  }))

  default = {}
}

variable "application_security_group_ids" {
  description = "Application Security Group IDs to associate with the endpoint"
  type        = list(string)
  default     = []
}

# ==================================================
# TAGS
# ==================================================

variable "tags" {
  description = "Tags applied to the Private Endpoint"
  type        = map(string)
  default     = {}
}
