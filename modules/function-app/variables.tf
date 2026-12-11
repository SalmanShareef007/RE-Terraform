
variable "name" {
  type        = string
  description = "Function App name."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group name."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "service_plan_id" {
  type        = string
  description = "Flex Consumption plan ID."
}

variable "storage_account_name" {
  type        = string
  description = "Function App storage account name."
}

variable "storage_container_name" {
  type        = string
  description = "Deployment package Blob container name."
}

variable "storage_account_access_key" {
  type        = string
  description = "Storage account key, if using key-based authentication."
  default     = null
  sensitive   = true
}

variable "storage_authentication_type" {
  type        = string
  description = "Storage authentication type."
  default     = "StorageAccountConnectionString"
}

variable "runtime_name" {
  type        = string
  description = "Function runtime: node, python, dotnet-isolated, java or powershell."
}

variable "runtime_version" {
  type        = string
  description = "Function runtime version."
}

variable "instance_memory_in_mb" {
  type        = number
  description = "Flex Consumption instance memory."
  default     = 2048
}

variable "maximum_instance_count" {
  type        = number
  description = "Maximum Function App instances."
  default     = 100
}

variable "https_only" {
  type    = bool
  default = true
}

variable "public_network_access_enabled" {
  type    = bool
  default = false
}

variable "virtual_network_subnet_id" {
  type        = string
  description = "Delegated subnet ID for outbound VNet integration."
  default     = null
}

variable "identity_type" {
  type    = string
  default = "SystemAssigned"
}

variable "user_assigned_identity_ids" {
  type    = list(string)
  default = []
}

variable "app_settings" {
  type      = map(string)
  default   = {}
  sensitive = true
}

variable "tags" {
  type    = map(string)
  default = {}
}


variable "storage_container_endpoint" {
  description = "Full Blob container endpoint for the deployment package."
  type        = string
}