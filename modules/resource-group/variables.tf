
variable "name" {
  description = "Name of the Azure Resource Group."
  type        = string

  validation {
    condition     = can(regex("^[-\\w._()]{1,89}[-\\w_()]$", var.name))
    error_message = "Resource Group name must be 1-90 characters and may not end with a period."
  }
}

variable "location" {
  description = "Azure region for the Resource Group."
  type        = string
}

variable "lock_level" {
  description = "Optional management lock level: CanNotDelete or ReadOnly. No lock when null"
  type        = string
  default     = null

  validation {
    condition     = var.lock_level == null || contains(["CanNotDelete", "ReadOnly"], coalesce(var.lock_level, "x"))
    error_message = "lock_level must be null, CanNotDelete or ReadOnly."
  }
}

variable "tags" {
  description = "Tags to assign to the Resource Group."
  type        = map(string)
  default     = {}
}
