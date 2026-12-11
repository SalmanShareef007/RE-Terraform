# Bootstrap this storage account once (outside this configuration), with
# versioning and soft delete enabled, and grant "Storage Blob Data Contributor".
resource_group_name  = "rg-royalenfield-tfstate"
storage_account_name = "<tfstate-storage-account>"
container_name       = "tfstate"
key                  = "dev/central-india/terraform.tfstate"