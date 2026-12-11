locals {
  os_type = lower(var.os_type)

  os_type_name = {
    linux            = "Linux"
    windows          = "Windows"
    windowscontainer = "WindowsContainer"
  }[local.os_type]

  common_tags = var.tags
}