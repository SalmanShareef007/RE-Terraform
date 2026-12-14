locals {
  common_tags = var.tags

  # ==================================================
  # SUBNET ROLES
  # ==================================================

  subnet_role_names = ["inbound", "outbound", "private", "la"]

  web_server_farm_delegation_actions = ["Microsoft.Network/virtualNetworks/subnets/action"]

  # Role defaults; an explicit delegation in tfvars always wins
  subnet_role_delegations = {
    outbound = {
      name = "appservice-delegation"
      service_delegation = {
        name    = "Microsoft.Web/serverFarms"
        actions = local.web_server_farm_delegation_actions
      }
    }

    la = {
      name = "logicapps-delegation"
      service_delegation = {
        name    = "Microsoft.Web/serverFarms"
        actions = local.web_server_farm_delegation_actions
      }
    }
  }

  subnet_roles = {
    for key, subnet in var.vnet.subnets :
    key => coalesce(
      subnet.role,
      contains(local.subnet_role_names, trimprefix(key, "snet-")) ? trimprefix(key, "snet-") : "custom"
    )
  }

  vnet_subnets = {
    for key, subnet in var.vnet.subnets :
    key => {
      name              = subnet.name
      address_prefixes  = subnet.address_prefixes
      service_endpoints = subnet.service_endpoints

      delegation = (
        !subnet.delegation_enabled ? null :
        subnet.delegation != null ? subnet.delegation :
        try(local.subnet_role_delegations[local.subnet_roles[key]], null)
      )

      private_endpoint_network_policies = subnet.private_endpoint_network_policies
      default_outbound_access_enabled   = subnet.default_outbound_access_enabled
      network_security_group_id         = subnet.network_security_group_id
      route_table_id                    = subnet.route_table_id
    }
  }

  # role => subnet key (null when the role is not configured)
  role_subnet_keys = {
    for role in local.subnet_role_names :
    role => one([for key, subnet_role in local.subnet_roles : key if subnet_role == role])
  }


  # ==================================================
  # PRIVATE DNS ZONE LOOKUP
  # ==================================================

  dns_zone_keys_by_name = {
    for key, zone in var.private_dns_zones :
    zone.zone_name => key...
  }

  sites_dns_zone_key = try(local.dns_zone_keys_by_name["privatelink.azurewebsites.net"][0], null)


  # ==================================================
  # LOG ANALYTICS
  # ==================================================

  log_analytics_enabled      = var.log_analytics != null
  log_analytics_workspace_id = try(module.log_analytics["main"].id, null)


  # ==================================================
  # LOGIC APPS
  # ==================================================

  logic_app_plans  = var.enable_logic_app_plans ? var.logic_app_plans : {}
  storage_accounts = var.enable_storage_accounts ? var.storage_accounts : {}

  logic_apps = {
    for key, app in(var.enable_logic_apps ? var.logic_apps : {}) :
    key => merge(app, {
      vnet_integration_subnet_key = app.vnet_integration_enabled ? try(coalesce(app.subnet_key, local.role_subnet_keys.la), null) : null

      private_endpoint = app.private_endpoint == null ? null : {
        name                 = coalesce(app.private_endpoint.name, "pe-${app.name}")
        subnet_key           = coalesce(app.private_endpoint.subnet_key, local.role_subnet_keys.private, "__missing_private_subnet__")
        private_dns_zone_key = coalesce(app.private_endpoint.private_dns_zone_key, local.sites_dns_zone_key, "__missing_privatelink_azurewebsites_net_zone__")
      }
    })
  }


  # ==================================================
  # PRIVATE ENDPOINTS
  # Keys come only from input variables so for_each is known at plan time.
  # A "__missing_*__" key fails at plan with an Invalid index error naming what is missing.
  # ==================================================

  logic_app_private_endpoints = {
    for key, app in local.logic_apps :
    "logic-${key}" => {
      name                 = app.private_endpoint.name
      subnet_key           = app.private_endpoint.subnet_key
      private_dns_zone_key = app.private_endpoint.private_dns_zone_key
      resource_id          = module.logic_apps[key].id
      subresource_names    = ["sites"]
    }
    if app.private_endpoint != null
  }

  storage_private_endpoints = merge({}, [
    for sa_key, sa in local.storage_accounts : {
      for pe_key, pe in sa.private_endpoints :
      "st-${sa_key}-${pe_key}" => {
        name       = coalesce(pe.name, "pe-${sa.name}-${pe.subresource_name}")
        subnet_key = coalesce(pe.subnet_key, local.role_subnet_keys.private, "__missing_private_subnet__")
        private_dns_zone_key = coalesce(
          pe.private_dns_zone_key,
          try(local.dns_zone_keys_by_name["privatelink.${pe.subresource_name}.core.windows.net"][0], null),
          "__missing_privatelink_${pe.subresource_name}_core_windows_net_zone__"
        )
        resource_id       = module.storage_accounts[sa_key].id
        subresource_names = [pe.subresource_name]
      }
    }
  ]...)

  manual_private_endpoints = {
    for key, pe in var.private_endpoints :
    "custom-${key}" => {
      name                 = pe.name
      subnet_key           = coalesce(pe.subnet_key, local.role_subnet_keys.private, "__missing_private_subnet__")
      private_dns_zone_key = pe.private_dns_zone_key
      resource_id          = pe.resource_id
      subresource_names    = pe.subresource_names
    }
  }

  private_endpoints = merge(
    local.logic_app_private_endpoints,
    local.storage_private_endpoints,
    local.manual_private_endpoints
  )
}