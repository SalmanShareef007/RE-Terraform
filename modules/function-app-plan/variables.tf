
variable "name" {
  description = "Name of the Flex Consumption plan."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group containing the plan."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
  default     = {}
}
