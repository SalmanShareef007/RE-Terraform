
variable "name" {
  description = "Name of the user-assigned managed identity"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{2,127}$", var.name))
    error_message = "name must be 3-128 characters of letters, numbers, hyphens and underscores, starting with a letter or number."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group"
  type        = string
}

variable "location" {
  description = "Azure region for the identity"
  type        = string
}

variable "tags" {
  description = "Tags applied to the identity"
  type        = map(string)
  default     = {}
}