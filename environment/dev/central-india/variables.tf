
# ==================================================
# SUBSCRIPTION
# ==================================================

variable "subscription_id" {
  description = "Azure subscription ID. When null the ARM_SUBSCRIPTION_ID environment variable is used."
  type        = string
  default     = null
}


# ==================================================
# GENERAL
# ==================================================

variable "location" {
  description = "Azure deployment region."
  type        = string
}

variable "resource_group_name" {
  description = "Environment Resource Group name."
  type        = string
}

variable "resource_group_lock_level" {
  description = "Optional lock on the Resource Group: CanNotDelete or ReadOnly. Use in production only."
  type        = string
  default     = null
}

variable "tags" {
  description = "Common resource tags. Environment, Project and ManagedBy are mandatory."
  type        = map(string)

  validation {
    condition = alltrue([
      for required in ["Environment", "Project", "ManagedBy"] :
      contains(keys(var.tags), required)
    ])
    error_message = "tags must include Environment, Project and ManagedBy."
  }
}


# ==================================================
# VIRTUAL NETWORK
# ==================================================
# Subnet roles (all optional):
#   inbound  - ingress services such as Application Gateway (no delegation)
#   outbound - App Service VNet integration (delegated to Microsoft.Web/serverFarms)
#   private  - Private Endpoints
#   la       - Logic App Standard VNet integration (delegated to Microsoft.Web/serverFarms)
# The role defaults to the key without the "snet-" prefix, so keys
# snet-inbound / snet-outbound / snet-private / snet-la pick up their role
# automatically. Any other key is a custom subnet unless role is set.

variable "vnet" {
  description = "Virtual Network configuration with role-based subnets."

  type = object({
    name          = string
    address_space = list(string)
    dns_servers   = optional(list(string), [])

    subnets = optional(map(object({
      role              = optional(string)
      name              = optional(string)
      address_prefixes  = list(string)
      service_endpoints = optional(list(string), [])

      # Explicit delegation overrides the role default; delegation_enabled = false removes it
      delegation_enabled = optional(bool, true)
      delegation = optional(object({
        name = string

        service_delegation = object({
          name    = string
          actions = list(string)
        })
      }))

      private_endpoint_network_policies = optional(string, "Disabled")
      default_outbound_access_enabled   = optional(bool)
      network_security_group_id         = optional(string)
      route_table_id                    = optional(string)
    })), {})
  })

  validation {
    condition = alltrue([
      for subnet in values(var.vnet.subnets) :
      subnet.role == null || contains(["inbound", "outbound", "private", "la", "custom"], coalesce(subnet.role, "custom"))
    ])
    error_message = "Subnet role must be inbound, outbound, private, la or custom."
  }

  validation {
    condition = alltrue([
      for role in ["inbound", "outbound", "private", "la"] :
      length([
        for key, subnet in var.vnet.subnets : key
        if coalesce(
          subnet.role,
          contains(["inbound", "outbound", "private", "la"], trimprefix(key, "snet-")) ? trimprefix(key, "snet-") : "custom"
        ) == role
      ]) <= 1
    ])
    error_message = "Each subnet role (inbound, outbound, private, la) can be assigned to at most one subnet."
  }
}


# ==================================================
# PRIVATE DNS
# ==================================================

variable "private_dns_zones" {
  description = "Private DNS Zones keyed by identifier. Private endpoints find their zone by zone_name when no key is given."

  type = map(object({
    zone_name            = string
    registration_enabled = optional(bool, false)
  }))

  default = {}
}


# ==================================================
# LOG ANALYTICS
# ==================================================

variable "log_analytics" {
  description = "Log Analytics Workspace configuration. Set to null to skip the workspace and all diagnostic settings."

  type = object({
    name                           = string
    sku                            = optional(string, "PerGB2018")
    retention_in_days              = optional(number, 30)
    daily_quota_gb                 = optional(number, -1)
    internet_ingestion_access_type = optional(string, "Disabled")
    internet_query_access_type     = optional(string, "Disabled")
    local_authentication_enabled   = optional(bool, false)
    lock_level                     = optional(string)
  })

  default = null
}


# ==================================================
# APP SERVICE PLANS
# ==================================================

variable "app_service_plans" {
  description = "App Service plans keyed by plan identifier."

  type = map(object({
    name                     = string
    os_type                  = string
    sku_name                 = string
    worker_count             = optional(number, 1)
    per_site_scaling_enabled = optional(bool, false)
    zone_balancing_enabled   = optional(bool, false)

    autoscale = optional(object({
      minimum_capacity        = number
      default_capacity        = number
      maximum_capacity        = number
      cpu_scale_out_threshold = optional(number, 70)
      cpu_scale_in_threshold  = optional(number, 30)
      notification_emails     = optional(list(string), [])
    }))
  }))

  default = {}
}


# ==================================================
# APP SERVICES - INCREMENTAL GROUPS
# ==================================================
# One common configuration, one instance per suffix.
# Generated key:  <group key>_<suffix>      e.g. app_01
# Generated name: <name_prefix>-<suffix>    e.g. re-az-in-d-mdwapi-app-01
# Private endpoint name: <private_endpoint.name_prefix>-<suffix>, default pe-<app name>

variable "app_service_groups" {
  description = "App Services generated from a shared configuration and a list of instance suffixes."

  type = map(object({
    name_prefix       = string
    instance_suffixes = list(string)

    os_type  = string
    plan_key = string

    # Inbound public access: true = public, false = private only,
    # null = automatic (public only when no private endpoint is configured)
    public_network_access_enabled = optional(bool)

    # VNet integration defaults to the outbound subnet when it exists
    vnet_integration_enabled = optional(bool, true)
    subnet_key               = optional(string)
    vnet_route_all_enabled   = optional(bool, true)

    application_stack = optional(object({
      docker_image_name   = optional(string)
      docker_registry_url = optional(string)
      dotnet_version      = optional(string)
      java_version        = optional(string)
      node_version        = optional(string)
      php_version         = optional(string)
      python_version      = optional(string)
      go_version          = optional(string)
      java_server         = optional(string)
      java_server_version = optional(string)
      current_stack       = optional(string)
      python              = optional(bool)
    }))

    health_check_path        = optional(string)
    app_settings             = optional(map(string), {})
    sticky_app_setting_names = optional(list(string), [])

    role_assignments = optional(map(object({
      scope                = string
      role_definition_name = optional(string)
      role_definition_id   = optional(string)
    })), {})

    # {} enables a private endpoint with all defaults
    private_endpoint = optional(object({
      name_prefix          = optional(string)
      subnet_key           = optional(string)
      private_dns_zone_key = optional(string)
    }))
  }))

  default = {}

  validation {
    condition = alltrue([
      for group in values(var.app_service_groups) :
      length(group.instance_suffixes) > 0 &&
      length(distinct(group.instance_suffixes)) == length(group.instance_suffixes)
    ])
    error_message = "Each App Service group needs at least one instance suffix, and suffixes must be unique within the group."
  }

  validation {
    condition = alltrue([
      for group in values(var.app_service_groups) :
      try(lower(group.os_type) == lower(var.app_service_plans[group.plan_key].os_type), false)
    ])
    error_message = "Each App Service group must reference an existing plan with the same operating system."
  }

  validation {
    condition = alltrue([
      for group in values(var.app_service_groups) :
      (group.subnet_key == null || contains(keys(var.vnet.subnets), coalesce(group.subnet_key, "__none__"))) &&
      (try(group.private_endpoint.subnet_key, null) == null || contains(keys(var.vnet.subnets), coalesce(try(group.private_endpoint.subnet_key, null), "__none__"))) &&
      (try(group.private_endpoint.private_dns_zone_key, null) == null || contains(keys(var.private_dns_zones), coalesce(try(group.private_endpoint.private_dns_zone_key, null), "__none__")))
    ])
    error_message = "App Service group subnet_key and private endpoint keys must exist in vnet.subnets and private_dns_zones."
  }
}


# ==================================================
# APP SERVICES - MANUAL
# ==================================================

variable "app_services" {
  description = "Individually defined App Services keyed by identifier. Keys and names must not clash with generated group instances."

  type = map(object({
    name     = string
    os_type  = string
    plan_key = string

    # Inbound public access: true = public, false = private only,
    # null = automatic (public only when no private endpoint is configured)
    public_network_access_enabled = optional(bool)

    vnet_integration_enabled = optional(bool, true)
    subnet_key               = optional(string)
    vnet_route_all_enabled   = optional(bool, true)

    application_stack = optional(object({
      docker_image_name   = optional(string)
      docker_registry_url = optional(string)
      dotnet_version      = optional(string)
      java_version        = optional(string)
      node_version        = optional(string)
      php_version         = optional(string)
      python_version      = optional(string)
      go_version          = optional(string)
      java_server         = optional(string)
      java_server_version = optional(string)
      current_stack       = optional(string)
      python              = optional(bool)
    }))

    health_check_path        = optional(string)
    app_settings             = optional(map(string), {})
    sticky_app_setting_names = optional(list(string), [])

    role_assignments = optional(map(object({
      scope                = string
      role_definition_name = optional(string)
      role_definition_id   = optional(string)
    })), {})

    private_endpoint = optional(object({
      name                 = optional(string)
      subnet_key           = optional(string)
      private_dns_zone_key = optional(string)
    }))
  }))

  default = {}

  validation {
    condition = alltrue([
      for app in values(var.app_services) :
      try(lower(app.os_type) == lower(var.app_service_plans[app.plan_key].os_type), false)
    ])
    error_message = "Each App Service must reference an existing plan with the same operating system."
  }

  validation {
    condition = alltrue([
      for app in values(var.app_services) :
      (app.subnet_key == null || contains(keys(var.vnet.subnets), coalesce(app.subnet_key, "__none__"))) &&
      (try(app.private_endpoint.subnet_key, null) == null || contains(keys(var.vnet.subnets), coalesce(try(app.private_endpoint.subnet_key, null), "__none__"))) &&
      (try(app.private_endpoint.private_dns_zone_key, null) == null || contains(keys(var.private_dns_zones), coalesce(try(app.private_endpoint.private_dns_zone_key, null), "__none__")))
    ])
    error_message = "App Service subnet_key and private endpoint keys must exist in vnet.subnets and private_dns_zones."
  }

  # Manual and generated App Services share one module call, so keys and names must be unique across both
  validation {
    condition = length(setintersection(
      toset(keys(var.app_services)),
      toset(flatten([
        for group_key, group in var.app_service_groups : [
          for suffix in group.instance_suffixes : "${group_key}_${suffix}"
        ]
      ]))
    )) == 0
    error_message = "A manual App Service key clashes with a generated key (<group key>_<suffix>)."
  }

  validation {
    condition = (
      length(distinct(concat(
        [for app in values(var.app_services) : lower(app.name)],
        flatten([
          for group in values(var.app_service_groups) : [
            for suffix in group.instance_suffixes : lower("${group.name_prefix}-${suffix}")
          ]
        ])
      ))) ==
      length(var.app_services) + length(flatten([for group in values(var.app_service_groups) : group.instance_suffixes]))
    )
    error_message = "App Service names must be unique across manual entries and generated group instances."
  }
}


# ==================================================
# APP SERVICE SETTINGS
# ==================================================

variable "app_service_settings" {
  description = "Shared site and diagnostic settings for every App Service."

  type = object({
    always_on               = bool
    minimum_tls_version     = string
    ftps_state              = string
    http2_enabled           = bool
    diagnostic_setting_name = string
    log_categories          = list(string)
    metric_categories       = list(string)
  })

  default = {
    always_on               = true
    minimum_tls_version     = "1.2"
    ftps_state              = "Disabled"
    http2_enabled           = true
    diagnostic_setting_name = "app-service-diagnostics"
    log_categories          = ["AppServiceHTTPLogs", "AppServiceConsoleLogs", "AppServiceAppLogs"]
    metric_categories       = ["AllMetrics"]
  }
}


# ==================================================
# LOGIC APP WORKFLOW STANDARD PLANS
# ==================================================

variable "logic_app_plans" {
  description = "Workflow Standard plans for Logic App Standard workloads."

  type = map(object({
    name                         = string
    sku_name                     = string
    worker_count                 = optional(number, 1)
    maximum_elastic_worker_count = optional(number)
    per_site_scaling_enabled     = optional(bool, false)
    zone_balancing_enabled       = optional(bool, false)
    team                         = string
  }))

  default = {}

  validation {
    condition = alltrue([
      for plan in values(var.logic_app_plans) :
      contains(["WS1", "WS2", "WS3"], plan.sku_name)
    ])
    error_message = "Logic App Workflow Standard plans must use WS1, WS2, or WS3."
  }
}


# ==================================================
# LOGIC APP STANDARD INSTANCES
# ==================================================

variable "logic_apps" {
  description = "Logic App Standard instances to provision."

  type = map(object({
    name     = string
    plan_key = string
    team     = string

    # Empty workflow shells; name defaults to the map key
    workflows = optional(map(object({
      name = optional(string)
      kind = optional(string, "Stateful")
    })), {})

    # Storage: storage_account_key is a key in var.storage_accounts
    storage_authentication_type     = optional(string, "AccessKey")
    storage_account_key             = optional(string)
    storage_key_vault_secret_id     = optional(string)
    key_vault_reference_identity_id = optional(string)
    vnet_content_share_enabled      = optional(bool, false)

    identity_type              = optional(string, "SystemAssigned")
    user_assigned_identity_ids = optional(list(string), [])

    role_assignments = optional(map(object({
      scope                = string
      role_definition_name = optional(string)
      role_definition_id   = optional(string)
    })), {})

    application_insights_connection_string = optional(string)

    # VNet integration defaults to the la subnet when it exists
    vnet_integration_enabled = optional(bool, true)
    subnet_key               = optional(string)
    vnet_route_all_enabled   = optional(bool, false)

    public_network_access = optional(string, "Disabled")
    https_only            = optional(bool, true)

    # {} enables a private endpoint with all defaults
    private_endpoint = optional(object({
      name                 = optional(string)
      subnet_key           = optional(string)
      private_dns_zone_key = optional(string)
    }))

    diagnostics_enabled = optional(bool, true)
    app_settings        = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue([
      for app in values(var.logic_apps) :
      contains(["AccessKey", "KeyVault"], app.storage_authentication_type)
    ])
    error_message = "storage_authentication_type must be AccessKey or KeyVault."
  }

  validation {
    condition = alltrue([
      for app in values(var.logic_apps) :
      contains(keys(var.logic_app_plans), app.plan_key)
    ])
    error_message = "Each Logic App must reference an existing Logic App Workflow Standard plan."
  }

  validation {
    condition = alltrue([
      for app in values(var.logic_apps) :
      (app.storage_authentication_type != "AccessKey" && length(app.workflows) == 0) ||
      contains(keys(var.storage_accounts), coalesce(app.storage_account_key, "__none__"))
    ])
    error_message = "Logic Apps using AccessKey storage or defining workflows must set storage_account_key to a key in storage_accounts."
  }

  validation {
    condition = alltrue([
      for app in values(var.logic_apps) :
      (app.subnet_key == null || contains(keys(var.vnet.subnets), coalesce(app.subnet_key, "__none__"))) &&
      (try(app.private_endpoint.subnet_key, null) == null || contains(keys(var.vnet.subnets), coalesce(try(app.private_endpoint.subnet_key, null), "__none__"))) &&
      (try(app.private_endpoint.private_dns_zone_key, null) == null || contains(keys(var.private_dns_zones), coalesce(try(app.private_endpoint.private_dns_zone_key, null), "__none__")))
    ])
    error_message = "Logic App subnet_key and private endpoint keys must exist in vnet.subnets and private_dns_zones."
  }

  validation {
    condition = (
      length(distinct([for app in values(var.logic_apps) : lower(app.name)])) == length(var.logic_apps)
    )
    error_message = "Logic App names must be unique."
  }
}


# ==================================================
# STORAGE ACCOUNTS
# ==================================================

variable "storage_accounts" {
  description = "Storage Accounts to provision for different teams and workloads."

  type = map(object({
    name                     = string
    account_kind             = optional(string, "StorageV2")
    account_tier             = optional(string, "Standard")
    account_replication_type = optional(string, "ZRS")
    access_tier              = optional(string, "Hot")

    is_hns_enabled = optional(bool, false)
    nfsv3_enabled  = optional(bool, false)

    https_traffic_only_enabled        = optional(bool, true)
    min_tls_version                   = optional(string, "TLS1_2")
    public_network_access             = optional(string, "Disabled")
    shared_access_key_enabled         = optional(bool, false)
    default_to_oauth_authentication   = optional(bool, true)
    allow_nested_items_to_be_public   = optional(bool, false)
    infrastructure_encryption_enabled = optional(bool, false)
    local_user_enabled                = optional(bool, false)
    sas_expiration_period             = optional(string)
    lock_level                        = optional(string)

    identity_type              = optional(string)
    user_assigned_identity_ids = optional(list(string), [])

    large_file_share_enabled = optional(bool, false)

    network_rules = optional(object({
      default_action             = optional(string, "Deny")
      bypass                     = optional(list(string), ["AzureServices"])
      ip_rules                   = optional(list(string), [])
      virtual_network_subnet_ids = optional(list(string), [])
    }))

    # Keyed by short name, e.g. blob = { subresource_name = "blob" }.
    # subnet_key defaults to the private subnet; the DNS zone is found by privatelink.<subresource>.core.windows.net
    private_endpoints = optional(map(object({
      name                 = optional(string)
      subresource_name     = string
      subnet_key           = optional(string)
      private_dns_zone_key = optional(string)
    })), {})

    blob_service_enabled = optional(bool, false)

    blob_containers = optional(map(object({
      container_access_type = optional(string, "private")
    })), {})

    blob_versioning_enabled         = optional(bool, false)
    blob_change_feed_enabled        = optional(bool, false)
    blob_last_access_time_enabled   = optional(bool, false)
    blob_delete_retention_days      = optional(number)
    container_delete_retention_days = optional(number)

    lifecycle_rules = optional(map(object({
      blob_types                  = optional(list(string), ["blockBlob"])
      prefix_match                = optional(list(string), [])
      tier_to_cool_after_days     = optional(number)
      tier_to_archive_after_days  = optional(number)
      delete_after_days           = optional(number)
      delete_snapshots_after_days = optional(number)
      delete_versions_after_days  = optional(number)
    })), {})

    file_shares = optional(map(object({
      quota = number
    })), {})

    queues = optional(set(string), [])
    tables = optional(set(string), [])

    diagnostics_enabled = optional(bool, true)

    tags = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue(flatten([
      for sa in values(var.storage_accounts) : [
        for pe in values(sa.private_endpoints) :
        (pe.subnet_key == null || contains(keys(var.vnet.subnets), coalesce(pe.subnet_key, "__none__"))) &&
        (pe.private_dns_zone_key == null || contains(keys(var.private_dns_zones), coalesce(pe.private_dns_zone_key, "__none__")))
      ]
    ]))
    error_message = "Storage private endpoint subnet_key and private_dns_zone_key must exist in vnet.subnets and private_dns_zones."
  }
}


# ==================================================
# PRIVATE ENDPOINTS - MANUAL
# ==================================================
# For resources not managed above (for example an existing Key Vault).
# Endpoints for App Services, Logic Apps and Storage are generated automatically.

variable "private_endpoints" {
  description = "Additional private endpoints keyed by identifier. subnet_key defaults to the private subnet; no DNS zone group when private_dns_zone_key is null."

  type = map(object({
    name                 = string
    resource_id          = string
    subresource_names    = list(string)
    subnet_key           = optional(string)
    private_dns_zone_key = optional(string)
  }))

  default = {}

  validation {
    condition = alltrue([
      for pe in values(var.private_endpoints) :
      (pe.subnet_key == null || contains(keys(var.vnet.subnets), coalesce(pe.subnet_key, "__none__"))) &&
      (pe.private_dns_zone_key == null || contains(keys(var.private_dns_zones), coalesce(pe.private_dns_zone_key, "__none__")))
    ])
    error_message = "Private endpoint subnet_key and private_dns_zone_key must exist in vnet.subnets and private_dns_zones."
  }
}

# --------------------------------------------------
# MODULE ENABLE / DISABLE SWITCHES
# --------------------------------------------------

variable "enable_networking" {
  type    = bool
  default = false
}

variable "enable_private_dns" {
  type    = bool
  default = false
}

variable "enable_private_endpoints" {
  type    = bool
  default = false
}

variable "enable_log_analytics" {
  type    = bool
  default = true
}

variable "enable_app_service_plans" {
  type    = bool
  default = true
}

variable "enable_app_services" {
  type    = bool
  default = true
}

variable "enable_logic_app_plans" {
  type    = bool
  default = true
}

variable "enable_logic_apps" {
  type    = bool
  default = true
}

variable "enable_storage_accounts" {
  type    = bool
  default = true
}