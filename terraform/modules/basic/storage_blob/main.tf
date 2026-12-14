resource "azurerm_storage_blob" "storage_blob" {
  name                 = var.remote_file_name
  storage_container_id = var.storage_container_id
  type                 = var.type
  source               = var.local_source
  content_type         = var.content_type
}
