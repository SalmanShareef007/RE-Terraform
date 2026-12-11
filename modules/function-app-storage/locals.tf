locals {
  common_tags = var.tags

  # Host storage uses blobs (leases, keys), queues and tables
  diagnostic_services = ["blob", "queue", "table"]

  # Keys are static (principal key + role) so plans work before principal IDs are known
  role_assignments = merge([
    for principal_key, principal in var.role_assignments : {
      for role in principal.role_definition_names :
      "${principal_key}|${role}" => {
        principal_id         = principal.principal_id
        principal_type       = principal.principal_type
        role_definition_name = role
      }
    }
  ]...)

  container_endpoints = {
    for name in var.containers :
    name => "${azurerm_storage_account.this.primary_blob_endpoint}${name}"
  }
}
