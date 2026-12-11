# ==================================================
# APP SERVICE PLAN CONFIGURATION
# ==================================================

variable "name" {
  description = "Name of the App Service Plan"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing resource group"
  type        = string
}

variable "location" {
  description = "Azure region where the App Service Plan will be deployed"
  type        = string
}

variable "os_type" {
  description = "Operating system supported by the App Service Plan. Logic App Standard (WS*) plans must be windows"
  type        = string

  validation {
    condition     = contains(["linux", "windows", "windowscontainer"], lower(var.os_type))
    error_message = "os_type must be Linux, Windows or WindowsContainer."
  }
}

variable "sku_name" {
  description = "Plan SKU, such as B1, S1, P1v3, WS1 or EP1"
  type        = string

  validation {
    condition     = can(regex("^(F1|D1|B[1-3]|S[1-3]|P[0-5]m?v[2-4]|I[1-6]m?v2|WS[1-3]|EP[1-3]|Y1|FC1)$", var.sku_name))
    error_message = "sku_name is not a recognised App Service Plan SKU."
  }
}

variable "worker_count" {
  description = "Number of workers allocated to the App Service Plan"
  type        = number
  default     = 1

  validation {
    condition     = var.worker_count >= 1
    error_message = "worker_count must be at least 1."
  }
}

variable "maximum_elastic_worker_count" {
  description = "Maximum elastic workers for elastic SKUs (WS*, EP*). Provider default when null"
  type        = number
  default     = null
}

variable "per_site_scaling_enabled" {
  description = "Enable per-site scaling for applications sharing this plan"
  type        = bool
  default     = false
}

variable "zone_balancing_enabled" {
  description = "Enable availability zone balancing. Requires worker_count >= 2 and a zone-capable SKU"
  type        = bool
  default     = false
}

variable "autoscale" {
  description = "CPU-based autoscale for dedicated SKUs. Leave null for WS/EP/Y1/FC1 plans, which scale elastically"

  type = object({
    minimum_capacity        = number
    default_capacity        = number
    maximum_capacity        = number
    cpu_scale_out_threshold = optional(number, 70)
    cpu_scale_in_threshold  = optional(number, 30)
    notification_emails     = optional(list(string), [])
  })

  default = null

  validation {
    condition = var.autoscale == null || (
      try(var.autoscale.minimum_capacity, 1) <= try(var.autoscale.default_capacity, 1) &&
      try(var.autoscale.default_capacity, 1) <= try(var.autoscale.maximum_capacity, 1)
    )
    error_message = "autoscale requires minimum_capacity <= default_capacity <= maximum_capacity."
  }
}

variable "tags" {
  description = "Tags applied to the App Service Plan"
  type        = map(string)
  default     = {}
}