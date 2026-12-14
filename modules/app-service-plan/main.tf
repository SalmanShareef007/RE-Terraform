# ==================================================
# AZURE APP SERVICE PLAN
# ==================================================

resource "azurerm_service_plan" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  os_type  = { linux = "Linux", windows = "Windows", windowscontainer = "WindowsContainer" }[lower(var.os_type)]
  sku_name = var.sku_name

  worker_count                 = var.worker_count
  maximum_elastic_worker_count = var.maximum_elastic_worker_count

  per_site_scaling_enabled = var.per_site_scaling_enabled
  zone_balancing_enabled   = var.zone_balancing_enabled

  tags = var.tags

  lifecycle {
    precondition {
      condition     = !var.zone_balancing_enabled || var.worker_count >= 2
      error_message = "zone_balancing_enabled requires worker_count of at least 2."
    }

    precondition {
      condition     = !startswith(var.sku_name, "WS") || lower(var.os_type) == "windows"
      error_message = "Workflow Standard (WS*) plans must use os_type windows."
    }
  }
}


# ==================================================
# AUTOSCALE
# ==================================================

resource "azurerm_monitor_autoscale_setting" "this" {
  count = var.autoscale != null ? 1 : 0

  name                = "autoscale-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  target_resource_id  = azurerm_service_plan.this.id

  profile {
    name = "default"

    capacity {
      minimum = var.autoscale.minimum_capacity
      default = var.autoscale.default_capacity
      maximum = var.autoscale.maximum_capacity
    }

    rule {
      metric_trigger {
        metric_name        = "CpuPercentage"
        metric_resource_id = azurerm_service_plan.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = var.autoscale.cpu_scale_out_threshold
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = 1
        cooldown  = "PT5M"
      }
    }

    rule {
      metric_trigger {
        metric_name        = "CpuPercentage"
        metric_resource_id = azurerm_service_plan.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = var.autoscale.cpu_scale_in_threshold
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = 1
        cooldown  = "PT10M"
      }
    }
  }

  dynamic "notification" {
    for_each = length(var.autoscale.notification_emails) > 0 ? [1] : []

    content {
      email {
        custom_emails = var.autoscale.notification_emails
      }
    }
  }

  tags = var.tags
}