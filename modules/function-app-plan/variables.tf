# ==================================================
# FLEX CONSUMPTION PLAN CONFIGURATION
# ==================================================

variable "name" {
  description = "Name of the Flex Consumption plan (1-60 characters)"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{0,58}[a-zA-Z0-9]$|^[a-zA-Z0-9]$", var.name))
    error_message = "name must be 1-60 characters of letters, numbers and hyphens, and cannot start or end with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group"
  type        = string
}

variable "location" {
  description = "Azure region where the plan will be deployed"
  type        = string
}

variable "zone_balancing_enabled" {
  description = "Spread instances across availability zones. Only supported in zone-redundant Flex Consumption regions"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to the plan"
  type        = map(string)
  default     = {}
}
