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
  # APP SERVICES (incremental groups + manual entries)
  # ==================================================

  generated_app_services = merge({}, [
    for group_key, group in var.app_service_groups : {
      for suffix in group.instance_suffixes :
      "${group_key}_${suffix}" => {
        name                          = "${group.name_prefix}-${suffix}"
        os_type                       = group.os_type
        plan_key                      = group.plan_key
        public_network_access_enabled = group.public_network_access_enabled
        vnet_integration_enabled      = group.vnet_integration_enabled
        subnet_key                    = group.subnet_key
        vnet_route_all_enabled        = group.vnet_route_all_enabled
        application_stack             = group.application_stack
        health_check_path             = group.health_check_path
        app_settings                  = group.app_settings
        sticky_app_setting_names      = group.sticky_app_setting_names
        role_assignments              = group.role_assignments

        private_endpoint = group.private_endpoint == null ? null : {
          name                 = group.private_endpoint.name_prefix == null ? null : "${group.private_endpoint.name_prefix}-${suffix}"
          subnet_key           = group.private_endpoint.subnet_key
          private_dns_zone_key = group.private_endpoint.private_dns_zone_key
        }
      }
    }
  ]...)

  # Duplicate keys and names are rejected by the app_services variable validation
  app_services = {
    for key, app in merge(local.generated_app_services, var.app_services) :
    key => {
      name                     = app.name
      os_type                  = app.os_type
      plan_key                 = app.plan_key
      application_stack        = app.application_stack
      health_check_path        = app.health_check_path
      app_settings             = app.app_settings
      sticky_app_setting_names = app.sticky_app_setting_names
      role_assignments         = app.role_assignments

      vnet_integration_subnet_key = app.vnet_integration_enabled ? try(coalesce(app.subnet_key, local.role_subnet_keys.outbound), null) : null
      vnet_route_all_enabled      = app.vnet_route_all_enabled

      # Explicit tfvars value wins; otherwise public only when there is no private endpoint
      public_network_access_enabled = (
        app.public_network_access_enabled != null
        ? app.public_network_access_enabled
        : app.private_endpoint == null
      )

      private_endpoint = app.private_endpoint == null ? null : {
        name                 = coalesce(app.private_endpoint.name, "pe-${app.name}")
        subnet_key           = coalesce(app.private_endpoint.subnet_key, local.role_subnet_keys.private, "__missing_private_subnet__")
        private_dns_zone_key = coalesce(app.private_endpoint.private_dns_zone_key, local.sites_dns_zone_key, "__missing_privatelink_azurewebsites_net_zone__")
      }
    }
  }


  # ==================================================
  # LOGIC APPS
  # ==================================================

  logic_apps = {
    for key, app in var.logic_apps :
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

  app_service_private_endpoints = {
    for key, app in local.app_services :
    "app-${key}" => {
      name                 = app.private_endpoint.name
      subnet_key           = app.private_endpoint.subnet_key
      private_dns_zone_key = app.private_endpoint.private_dns_zone_key
      resource_id          = module.app_service[key].id
      subresource_names    = ["sites"]
    }
    if app.private_endpoint != null
  }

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
    for sa_key, sa in var.storage_accounts : {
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
    local.app_service_private_endpoints,
    local.logic_app_private_endpoints,
    local.storage_private_endpoints,
    local.manual_private_endpoints
  )
}