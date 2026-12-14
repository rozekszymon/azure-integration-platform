# Settings for dev. There are no secrets: every connection uses a managed identity,
# and the subscription comes from the service connection (ARM_SUBSCRIPTION_ID).
environment    = "dev"
workload       = "orders"
location       = "westeurope"
location_short = "weu"
name_suffix    = "01"

developer_group_object_ids = [] # Entra ID group object IDs that may manage dev secrets

# Torn down and rebuilt with the same names: no purge protection, shortest retention.
key_vault_purge_protection_enabled   = false
key_vault_soft_delete_retention_days = 7

tags = {
  environment = "dev"
  managed_by  = "terraform"
}
