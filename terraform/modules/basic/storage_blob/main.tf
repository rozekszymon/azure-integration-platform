resource "azurerm_storage_blob" "storage_blob" {
  name                 = var.remote_file_name
  storage_container_id = var.storage_container_id
  type                 = var.type
  source               = var.local_source
  content_type         = var.content_type
}

// Read-only SAS for the blob URL output. Valid from 24h ago for var.sas_validity_hours.
// Note: timestamp() makes this data source change on every plan, which is fine for a data source.
data "azurerm_storage_account_sas" "sas_token" {
  connection_string = var.storage_connection_string
  https_only        = true
  signed_version    = var.sas_signed_version

  resource_types {
    service   = true
    container = false
    object    = true
  }

  services {
    blob  = true
    queue = false
    table = false
    file  = false
  }

  start  = timeadd(timestamp(), "-24h")
  expiry = timeadd(timestamp(), "${var.sas_validity_hours}h")

  permissions {
    read    = true
    write   = false
    delete  = false
    list    = false
    add     = false
    create  = false
    update  = false
    process = false
    tag     = false
    filter  = false
  }
}
