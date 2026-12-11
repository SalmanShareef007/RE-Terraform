
locals {
  common_tags = var.tags

  # ==================================================
  # BLOB SERVICE
  # ==================================================

  create_blob_service = (
    var.blob_service_enabled ||
    length(var.blob_containers) > 0 ||
    var.blob_versioning_enabled ||
    var.blob_change_feed_enabled ||
    var.blob_last_access_time_enabled ||
    var.blob_delete_retention_days != null ||
    var.container_delete_retention_days != null
  )

  create_blob_containers = length(var.blob_containers) > 0

  # ==================================================
  # AZURE FILES
  # ==================================================

  create_file_service = (
    length(var.file_shares) > 0 ||
    var.large_file_share_enabled
  )

  create_file_shares = length(var.file_shares) > 0

  # ==================================================
  # QUEUE SERVICE
  # ==================================================

  create_queue_service = length(var.queues) > 0

  # ==================================================
  # TABLE SERVICE
  # ==================================================

  create_table_service = length(var.tables) > 0

  # ==================================================
  # NETWORK SECURITY
  # ==================================================

  network_rules_enabled = var.network_rules != null

  # ==================================================
  # DATA PROTECTION
  # ==================================================

  blob_versioning_enabled = (
    local.create_blob_service &&
    var.blob_versioning_enabled
  )

  blob_soft_delete_enabled = (
    var.blob_delete_retention_days != null
  )

  # Services that receive diagnostic settings
  diagnostic_services = compact([
    local.create_blob_service ? "blob" : "",
    local.create_file_service ? "file" : "",
    local.create_queue_service ? "queue" : "",
    local.create_table_service ? "table" : "",
  ])

  container_soft_delete_enabled = (
    var.container_delete_retention_days != null
  )
}
