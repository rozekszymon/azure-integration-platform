locals {
  secrets_by_name = { for secret in var.secrets : secret.secret_name => secret }
}

// Secrets are created once and never overwritten by Terraform afterwards (ignore_changes = [value]),
// so values can be rotated in the portal or by another process without drift.
resource "azurerm_key_vault_secret" "secret" {
  // Only the names are used as keys, so secret values never show up in the plan.
  for_each = nonsensitive(toset([for secret in var.secrets : secret.secret_name]))

  name            = each.key
  value           = local.secrets_by_name[each.key].secret_value
  content_type    = local.secrets_by_name[each.key].content_type
  expiration_date = local.secrets_by_name[each.key].expiration_date
  key_vault_id    = var.key_vault_id

  lifecycle {
    ignore_changes = [value]
  }
}
