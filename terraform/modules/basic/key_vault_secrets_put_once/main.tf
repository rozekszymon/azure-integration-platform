// Secrets are written once with write-only values (Terraform >= 1.11): the value reaches Key Vault but never the
// plan file or the state. Terraform sends it again only when value_version changes, so the secret can be
// rotated in Key Vault (or by another process) without drift.
resource "azurerm_key_vault_secret" "secret" {
  for_each = { for secret in var.secrets : secret.secret_name => secret }

  name             = each.key
  value_wo         = var.secret_values[each.key]
  value_wo_version = var.value_version
  content_type     = each.value.content_type
  expiration_date  = each.value.expiration_date
  key_vault_id     = var.key_vault_id
}
