# PRIVATE NETWORK CONFIGURATION
# Function Apps, Logic Apps and storage are reached through private endpoints
# in snet-private and integrate outbound through delegated subnets.


# ==================================================
# SUBSCRIPTION
# ==================================================

subscription_id = "e0d5c9f8-b396-4687-9afd-3ac94623a6bd"


# ==================================================
# GENERAL
# ==================================================

location                  = "centralindia"
resource_group_name       = "rg-royalenfield-dev"
resource_group_lock_level = null

tags = {
  Environment = "dev"
  ManagedBy   = "Terraform"
  Project     = "RoyalEnfield"
}


# ==================================================
# VIRTUAL NETWORK
# ==================================================

vnet = {
  name = "vnet-royalenfield-dev-ci"
  # Address plan from environment/dev/01-in-dev (10.210.16.0/20)
  address_space = ["10.210.16.0/20"]
  dns_servers   = []

  subnets = {
    # Function Apps (non-bank): Logistics, Sales/CRM/DMS, HR/SAP, Data
    snet-fnapps = {
      name             = "re-az-in-d-fnapps-snet-01"
      address_prefixes = ["10.210.25.0/25"]
      delegation = {
        name = "flex-consumption-delegation"
        service_delegation = {
          name    = "Microsoft.App/environments"
          actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
        }
      }
    }

    # Function Apps (bank & finance only)
    snet-fnappsbank = {
      name             = "re-az-in-d-fnappsbank-snet-01"
      address_prefixes = ["10.210.26.0/25"]
      delegation = {
        name = "flex-consumption-delegation"
        service_delegation = {
          name    = "Microsoft.App/environments"
          actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
        }
      }
    }

    # Logic App Standard VNet integration (role la, Microsoft.Web/serverFarms delegation)
    snet-la = {
      name             = "re-az-in-d-lapps-snet-01"
      address_prefixes = ["10.210.24.0/24"]
    }

    # App Service VNet integration (role outbound, Microsoft.Web/serverFarms delegation)
    snet-outbound = {
      name             = "re-az-in-d-appsvc-snet-01"
      address_prefixes = ["10.210.27.0/26"]
    }

    # Private endpoints (role private)
    snet-private = {
      name             = "re-az-in-d-pe-snet-01"
      address_prefixes = ["10.210.16.0/22"]
    }
  }
}

# ==================================================
# PRIVATE DNS
# Private endpoints find their zone by name
# ==================================================

private_dns_zones = {
  sites = { zone_name = "privatelink.azurewebsites.net" }
  blob  = { zone_name = "privatelink.blob.core.windows.net" }
  file  = { zone_name = "privatelink.file.core.windows.net" }
  queue = { zone_name = "privatelink.queue.core.windows.net" }
  table = { zone_name = "privatelink.table.core.windows.net" }
}


# ==================================================
# LOG ANALYTICS
# ==================================================

log_analytics = {
  name                           = "law-royalenfield-dev-ci"
  sku                            = "PerGB2018"
  retention_in_days              = 30
  daily_quota_gb                 = -1
  internet_ingestion_access_type = "Enabled"
  internet_query_access_type     = "Enabled"
  local_authentication_enabled   = false
  lock_level                     = null
}


# ==================================================
# USER-ASSIGNED MANAGED IDENTITY
# Shared by every Function App for host storage access
# ==================================================

managed_identities = {
  middleware = {
    name = "re-az-in-d-middleware-id-01"
  }
}


# ==================================================
# FUNCTION APP STORAGE
# Host + deployment storage. One app-package-<app> container per Function App
# is created automatically. Private endpoints: blob, queue, table.
# ==================================================

function_app_storage_accounts = {
  shared = {
    name                     = "reazindmdwfnst01"
    account_replication_type = "LRS"
    public_network_access    = "Disabled"
    lock_level               = null

    identity_keys = ["middleware"]

    tags = {
      Team = "Middleware"
    }
  }
}


# ==================================================
# FUNCTION APPS (Flex Consumption FC1)
# Source: inventory/RE Middleware__Infra Request_Function App.xlsx, sheet "Function Apps - DEV"
# Names: <prefix>-<purpose>-fnapps[-NN], <prefix>-<purpose>-asp[-NN], app-package-<purpose>[-NN]
# Defaults: python 3.13, 2048 MB, 100 instances, storage "shared", identity "middleware"
# ==================================================

name_prefix = "re-az-in-d"

# One app per service group
function_apps = {
  hdfcdealerbalancecheck = {
    purpose       = "hdfcdealerbalancecheck"
    service_group = "Banking & finance"
    subnet_key    = "snet-fnappsbank"
  }

  sapmaersksendrequest = {
    purpose       = "sapmaersksendrequest"
    service_group = "Logistics, transport & WMS"
    subnet_key    = "snet-fnapps"
  }

  epcgetvindetails = {
    purpose       = "epcgetvindetails"
    service_group = "Sales, CRM, DMS & dealer"
    subnet_key    = "snet-fnapps"
  }

  translator = {
    purpose       = "translator"
    service_group = "HR, PLM, SAP master & file conversion"
    subnet_key    = "snet-fnapps"
  }

  blobparser = {
    purpose       = "blobparser"
    service_group = "Data, blob & bulk pipelines"
    subnet_key    = "snet-fnapps"
  }
}


# ==================================================
# APP SERVICES
# Names: re-az-in-d-mdwapi-asp, re-az-in-d-mdwapi-app-01 ... -05
# ==================================================

app_service_plans = {
  mdwapi = {
    purpose  = "mdwapi"
    os_type  = "Linux"
    sku_name = "B1"
  }
}

app_services = {
  mdwapi-01 = {
    purpose           = "mdwapi"
    sequence          = "01"
    plan_key          = "mdwapi"
    application_stack = { node_version = "22-lts" }
    app_settings      = { WEBSITE_RUN_FROM_PACKAGE = "1", APP_ENV = "dev" }
  }

  mdwapi-02 = {
    purpose           = "mdwapi"
    sequence          = "02"
    plan_key          = "mdwapi"
    application_stack = { node_version = "22-lts" }
    app_settings      = { WEBSITE_RUN_FROM_PACKAGE = "1", APP_ENV = "dev" }
  }

  mdwapi-03 = {
    purpose           = "mdwapi"
    sequence          = "03"
    plan_key          = "mdwapi"
    application_stack = { node_version = "22-lts" }
    app_settings      = { WEBSITE_RUN_FROM_PACKAGE = "1", APP_ENV = "dev" }
  }

  mdwapi-04 = {
    purpose           = "mdwapi"
    sequence          = "04"
    plan_key          = "mdwapi"
    application_stack = { node_version = "22-lts" }
    app_settings      = { WEBSITE_RUN_FROM_PACKAGE = "1", APP_ENV = "dev" }
  }

  mdwapi-05 = {
    purpose           = "mdwapi"
    sequence          = "05"
    plan_key          = "mdwapi"
    application_stack = { node_version = "22-lts" }
    app_settings      = { WEBSITE_RUN_FROM_PACKAGE = "1", APP_ENV = "dev" }
  }
}


# ==================================================
# LOGIC APP WORKFLOW STANDARD PLAN
# ==================================================

logic_app_plans = {
  middleware = {
    name                         = "re-az-in-d-mdwlapps-asp"
    sku_name                     = "WS1"
    worker_count                 = 1
    maximum_elastic_worker_count = null
    per_site_scaling_enabled     = false
    zone_balancing_enabled       = false
    team                         = "Middleware"
  }
}


# ==================================================
# LOGIC APP STANDARD INSTANCES
# Five representative groups from the inventory
# ==================================================

logic_apps = {

  banking = {
    name     = "re-az-in-d-bank-lapps"
    plan_key = "middleware"
    team     = "Banking"

    workflows = {
      "bank-int-axis-dealerdetails"      = { name = "bank-int-axis-dealerdetails" }
      "bank-int-idfc-dealerdetails"      = { name = "bank-int-idfc-dealerdetails" }
      "bank-int-idfc-fundrequest"        = { name = "bank-int-idfc-fundrequest" }
      "custome-bike-wapp-sap-payment"    = { name = "custome-bike-wapp-sap-payment" }
      "flying-flea-wapp-sap-payment-op"  = { name = "flying-flea-wapp-sap-payment-op" }
      "gexp-sap-fastcolab-budget-block"  = { name = "gexp-sap-fastcolab-budget-block" }
      "gexp-sap-fastcolab-budget-check"  = { name = "gexp-sap-fastcolab-budget-check" }
      "gexp-sap-fastcolab-comb-post"     = { name = "gexp-sap-fastcolab-comb-post" }
      "gexp-sap-fc-budget-unblock"       = { name = "gexp-sap-fc-budget-unblock" }
      "hdfc-dealer-balance-check"        = { name = "hdfc-dealer-balance-check" }
      "hdfc-dealer-balance-check-delete" = { name = "hdfc-dealer-balance-check-delete" }
      "hdfc-dealer-fund-request"         = { name = "hdfc-dealer-fund-request" }
      "hdfc-dealer-fund-status"          = { name = "hdfc-dealer-fund-status" }
      "hsbc-sap-sftp-transfer-nl"        = { name = "hsbc-sap-sftp-transfer-nl" }
      "hsbc-sap-sftp-transfer-reverse"   = { name = "hsbc-sap-sftp-transfer-reverse" }
      "hsbc-sap-to-sftp-transfer"        = { name = "hsbc-sap-to-sftp-transfer" }
      "hsbc-sap-to-sftp-transfer-india"  = { name = "hsbc-sap-to-sftp-transfer-india" }
      "icici-dealer-balance-check"       = { name = "icici-dealer-balance-check" }
      "icici-dealer-fund-request"        = { name = "icici-dealer-fund-request" }
      "icici-send-email-alert"           = { name = "icici-send-email-alert" }
      "icici-transaction-status"         = { name = "icici-transaction-status" }
      "sap-wellsfargo-cdf"               = { name = "sap-wellsfargo-cdf" }
      "sap-wellsfargo-send-creditmemo"   = { name = "sap-wellsfargo-send-creditmemo" }
      "sap-wellsfargo-uk-cdf"            = { name = "sap-wellsfargo-uk-cdf" }
      "sap-wellsfargo-uk-cdf-sendfile"   = { name = "sap-wellsfargo-uk-cdf-sendfile" }
      "sap-wf-send-warranty-card-layout" = { name = "sap-wf-send-warranty-card-layout" }
      "stripe-int-customer"              = { name = "stripe-int-customer" }
      "stripe-int-get-payment-method"    = { name = "stripe-int-get-payment-method" }
      "stripe-int-get-payment-status"    = { name = "stripe-int-get-payment-status" }
      "stripe-int-post-checkout-session" = { name = "stripe-int-post-checkout-session" }
      "stripe-int-post-payment-intents"  = { name = "stripe-int-post-payment-intents" }
      "wanderlust-sap-create-cust-pay"   = { name = "wanderlust-sap-create-cust-pay" }
      "wells-uk-creditmemo-cust-date"    = { name = "wells-uk-creditmemo-cust-date" }
      "wellsfargo-uk-sap-otb"            = { name = "wellsfargo-uk-sap-otb" }
    }


    storage_authentication_type = "AccessKey"
    storage_account_key         = "banking"

    # Outbound through snet-la; storage reached over its private endpoints
    vnet_route_all_enabled     = true
    vnet_content_share_enabled = true

    public_network_access = "Disabled"
    https_only            = true

    identity_type              = "SystemAssigned"
    user_assigned_identity_ids = []
    role_assignments           = {}

    # Inbound through pe-<name> in snet-private
    private_endpoint = {}

    diagnostics_enabled = true

    app_settings = {
      FUNCTIONS_WORKER_RUNTIME = "dotnet"
    }
  }

  data = {
    name     = "re-az-in-d-data-lapps"
    plan_key = "middleware"
    team     = "Data"

    workflows = {
      "multiple-email-alert-sender"      = { name = "multiple-email-alert-sender" }
      "recharge-vector-sap-send-fname"   = { name = "recharge-vector-sap-send-fname" }
      "recharge-vector-to-sap-primary"   = { name = "recharge-vector-to-sap-primary" }
      "sap-miy-email-tracker"            = { name = "sap-miy-email-tracker" }
      "sap-wsbot-getemail-details"       = { name = "sap-wsbot-getemail-details" }
      "snop-v4-mail-alerts"              = { name = "snop-v4-mail-alerts" }
      "use-logic-multi-mail-alrt-sender" = { name = "use-logic-multi-mail-alrt-sender" }
      "wingman2-simdetails-cbp-factre"   = { name = "wingman2-simdetails-cbp-factre" }
    }


    storage_authentication_type = "AccessKey"
    storage_account_key         = "data"

    # Outbound through snet-la; storage reached over its private endpoints
    vnet_route_all_enabled     = true
    vnet_content_share_enabled = true

    public_network_access = "Disabled"
    https_only            = true

    identity_type              = "SystemAssigned"
    user_assigned_identity_ids = []
    role_assignments           = {}

    # Inbound through pe-<name> in snet-private
    private_endpoint = {}

    diagnostics_enabled = true

    app_settings = {
      FUNCTIONS_WORKER_RUNTIME = "dotnet"
    }
  }

  dsv = {
    name     = "re-az-in-d-dsv-lapps"
    plan_key = "middleware"
    team     = "DSV"

    workflows = {
      "dsv-acknowledgement-dsv-sap"      = { name = "dsv-acknowledgement-dsv-sap" }
      "dsv-as2-inbound"                  = { name = "dsv-as2-inbound" }
      "dsv-dispatch-advice-dsv-sap"      = { name = "dsv-dispatch-advice-dsv-sap" }
      "dsv-dispatch-order-sap-dsv"       = { name = "dsv-dispatch-order-sap-dsv" }
      "dsv-inventory-movement-dsv-sap"   = { name = "dsv-inventory-movement-dsv-sap" }
      "dsv-inventory-report-dsv-sap"     = { name = "dsv-inventory-report-dsv-sap" }
      "dsv-product-data-sap-dsv"         = { name = "dsv-product-data-sap-dsv" }
      "dsv-receipt-confirm-dsv-sap"      = { name = "dsv-receipt-confirm-dsv-sap" }
      "dsv-receipt-notification-sap-dsv" = { name = "dsv-receipt-notification-sap-dsv" }
    }


    storage_authentication_type = "AccessKey"
    storage_account_key         = "dsv"

    # Outbound through snet-la; storage reached over its private endpoints
    vnet_route_all_enabled     = true
    vnet_content_share_enabled = true

    public_network_access = "Disabled"
    https_only            = true

    identity_type              = "SystemAssigned"
    user_assigned_identity_ids = []
    role_assignments           = {}

    # Inbound through pe-<name> in snet-private
    private_endpoint = {}

    diagnostics_enabled = true

    app_settings = {
      FUNCTIONS_WORKER_RUNTIME = "dotnet"
    }
  }

  hrsap = {
    name     = "re-az-in-d-hrsap-lapps"
    plan_key = "middleware"
    team     = "HR"

    workflows = {
      "int-lms-sf-adobe-user-create-upd" = { name = "int-lms-sf-adobe-user-create-upd" }
      "sap-tmf-data-integration"         = { name = "sap-tmf-data-integration" }
      "sf-employee-sap-access-info-sap"  = { name = "sf-employee-sap-access-info-sap" }
    }


    storage_authentication_type = "AccessKey"
    storage_account_key         = "hrsap"

    # Outbound through snet-la; storage reached over its private endpoints
    vnet_route_all_enabled     = true
    vnet_content_share_enabled = true

    public_network_access = "Disabled"
    https_only            = true

    identity_type              = "SystemAssigned"
    user_assigned_identity_ids = []
    role_assignments           = {}

    # Inbound through pe-<name> in snet-private
    private_endpoint = {}

    diagnostics_enabled = true

    app_settings = {
      FUNCTIONS_WORKER_RUNTIME = "dotnet"
    }
  }

  itsm = {
    name     = "re-az-in-d-itsm-lapps"
    plan_key = "middleware"
    team     = "ITSM"

    workflows = {
      "grid-ea-to-fd-update-ticket"     = { name = "grid-ea-to-fd-update-ticket" }
      "grid-ea-to-me-update-ticket"     = { name = "grid-ea-to-me-update-ticket" }
      "grid-fd-ticket-update-to-mw"     = { name = "grid-fd-ticket-update-to-mw" }
      "grid-fd-to-ea-update-ticket"     = { name = "grid-fd-to-ea-update-ticket" }
      "grid-freshdesk-ticket-to-ea-new" = { name = "grid-freshdesk-ticket-to-ea-new" }
      "grid-me-to-ea-create-ticket"     = { name = "grid-me-to-ea-create-ticket" }
      "grid-me-update-ticket-to-ea"     = { name = "grid-me-update-ticket-to-ea" }
    }


    storage_authentication_type = "AccessKey"
    storage_account_key         = "itsm"

    # Outbound through snet-la; storage reached over its private endpoints
    vnet_route_all_enabled     = true
    vnet_content_share_enabled = true

    public_network_access = "Disabled"
    https_only            = true

    identity_type              = "SystemAssigned"
    user_assigned_identity_ids = []
    role_assignments           = {}

    # Inbound through pe-<name> in snet-private
    private_endpoint = {}

    diagnostics_enabled = true

    app_settings = {
      FUNCTIONS_WORKER_RUNTIME = "dotnet"
    }
  }
}


# ==================================================
# STORAGE ACCOUNTS
# One dedicated account for each Logic App group (AccessKey storage)
# ==================================================

storage_accounts = {

  banking = {
    name                     = "reazindbanklast01"
    account_kind             = "StorageV2"
    account_tier             = "Standard"
    account_replication_type = "LRS"
    access_tier              = "Hot"

    is_hns_enabled = false
    nfsv3_enabled  = false

    https_traffic_only_enabled        = true
    min_tls_version                   = "TLS1_2"
    public_network_access             = "Enabled"
    shared_access_key_enabled         = true
    default_to_oauth_authentication   = true
    allow_nested_items_to_be_public   = false
    infrastructure_encryption_enabled = false
    local_user_enabled                = false
    lock_level                        = null

    # No firewall: Terraform manages workflow files on the share directly.
    # The Logic App reaches storage through the private endpoints below.
    network_rules = null

    private_endpoints = {
      blob  = { subresource_name = "blob" }
      file  = { subresource_name = "file" }
      queue = { subresource_name = "queue" }
      table = { subresource_name = "table" }
    }

    blob_service_enabled    = true
    blob_containers         = {}
    blob_versioning_enabled = false

    file_shares = {}
    queues      = []
    tables      = []

    diagnostics_enabled = true

    tags = {
      Team     = "Banking"
      Workload = "LogicApp"
    }
  }

  data = {
    name                     = "reazinddatalast01"
    account_kind             = "StorageV2"
    account_tier             = "Standard"
    account_replication_type = "LRS"
    access_tier              = "Hot"

    is_hns_enabled = false
    nfsv3_enabled  = false

    https_traffic_only_enabled        = true
    min_tls_version                   = "TLS1_2"
    public_network_access             = "Enabled"
    shared_access_key_enabled         = true
    default_to_oauth_authentication   = true
    allow_nested_items_to_be_public   = false
    infrastructure_encryption_enabled = false
    local_user_enabled                = false
    lock_level                        = null

    # No firewall: Terraform manages workflow files on the share directly.
    # The Logic App reaches storage through the private endpoints below.
    network_rules = null

    private_endpoints = {
      blob  = { subresource_name = "blob" }
      file  = { subresource_name = "file" }
      queue = { subresource_name = "queue" }
      table = { subresource_name = "table" }
    }

    blob_service_enabled    = true
    blob_containers         = {}
    blob_versioning_enabled = false

    file_shares = {}
    queues      = []
    tables      = []

    diagnostics_enabled = true

    tags = {
      Team     = "Data"
      Workload = "LogicApp"
    }
  }

  dsv = {
    name                     = "reazinddsvlast01"
    account_kind             = "StorageV2"
    account_tier             = "Standard"
    account_replication_type = "LRS"
    access_tier              = "Hot"

    is_hns_enabled = false
    nfsv3_enabled  = false

    https_traffic_only_enabled        = true
    min_tls_version                   = "TLS1_2"
    public_network_access             = "Enabled"
    shared_access_key_enabled         = true
    default_to_oauth_authentication   = true
    allow_nested_items_to_be_public   = false
    infrastructure_encryption_enabled = false
    local_user_enabled                = false
    lock_level                        = null

    # No firewall: Terraform manages workflow files on the share directly.
    # The Logic App reaches storage through the private endpoints below.
    network_rules = null

    private_endpoints = {
      blob  = { subresource_name = "blob" }
      file  = { subresource_name = "file" }
      queue = { subresource_name = "queue" }
      table = { subresource_name = "table" }
    }

    blob_service_enabled    = true
    blob_containers         = {}
    blob_versioning_enabled = false

    file_shares = {}
    queues      = []
    tables      = []

    diagnostics_enabled = true

    tags = {
      Team     = "DSV"
      Workload = "LogicApp"
    }
  }

  hrsap = {
    name                     = "reazindhrsaplast01"
    account_kind             = "StorageV2"
    account_tier             = "Standard"
    account_replication_type = "LRS"
    access_tier              = "Hot"

    is_hns_enabled = false
    nfsv3_enabled  = false

    https_traffic_only_enabled        = true
    min_tls_version                   = "TLS1_2"
    public_network_access             = "Enabled"
    shared_access_key_enabled         = true
    default_to_oauth_authentication   = true
    allow_nested_items_to_be_public   = false
    infrastructure_encryption_enabled = false
    local_user_enabled                = false
    lock_level                        = null

    # No firewall: Terraform manages workflow files on the share directly.
    # The Logic App reaches storage through the private endpoints below.
    network_rules = null

    private_endpoints = {
      blob  = { subresource_name = "blob" }
      file  = { subresource_name = "file" }
      queue = { subresource_name = "queue" }
      table = { subresource_name = "table" }
    }

    blob_service_enabled    = true
    blob_containers         = {}
    blob_versioning_enabled = false

    file_shares = {}
    queues      = []
    tables      = []

    diagnostics_enabled = true

    tags = {
      Team     = "HR"
      Workload = "LogicApp"
    }
  }

  itsm = {
    name                     = "reazinditsmlast01"
    account_kind             = "StorageV2"
    account_tier             = "Standard"
    account_replication_type = "LRS"
    access_tier              = "Hot"

    is_hns_enabled = false
    nfsv3_enabled  = false

    https_traffic_only_enabled        = true
    min_tls_version                   = "TLS1_2"
    public_network_access             = "Enabled"
    shared_access_key_enabled         = true
    default_to_oauth_authentication   = true
    allow_nested_items_to_be_public   = false
    infrastructure_encryption_enabled = false
    local_user_enabled                = false
    lock_level                        = null

    # No firewall: Terraform manages workflow files on the share directly.
    # The Logic App reaches storage through the private endpoints below.
    network_rules = null

    private_endpoints = {
      blob  = { subresource_name = "blob" }
      file  = { subresource_name = "file" }
      queue = { subresource_name = "queue" }
      table = { subresource_name = "table" }
    }

    blob_service_enabled    = true
    blob_containers         = {}
    blob_versioning_enabled = false

    file_shares = {}
    queues      = []
    tables      = []

    diagnostics_enabled = true

    tags = {
      Team     = "ITSM"
      Workload = "LogicApp"
    }
  }
}


# ==================================================
# PRIVATE ENDPOINTS - MANUAL
# For resources not managed in this configuration.
# ==================================================

private_endpoints = {
  # key_vault = {
  #   name                 = "pe-re-az-in-d-kv"
  #   resource_id          = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.KeyVault/vaults/<name>"
  #   subresource_names    = ["vault"]
  #   private_dns_zone_key = null   # add a privatelink.vaultcore.azure.net zone to private_dns_zones and reference it here
  # }
}


# --------------------------------------------------
# MODULE ENABLE / DISABLE CONFIGURATION
# --------------------------------------------------

enable_networking        = true
enable_private_dns       = true
enable_private_endpoints = true

enable_log_analytics = true

enable_logic_app_plans = true
enable_logic_apps      = true

enable_storage_accounts = true
