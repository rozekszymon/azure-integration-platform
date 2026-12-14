# Settings for tst. There are no secrets: every connection uses a managed identity,
# and the subscription comes from the service connection (ARM_SUBSCRIPTION_ID).
environment    = "tst"
workload       = "orders"
location       = "westeurope"
location_short = "weu"
name_suffix    = "01"

developer_group_object_ids = []

# Torn down and rebuilt with the same names: no purge protection, shortest retention.
key_vault_purge_protection_enabled   = false
key_vault_soft_delete_retention_days = 7

tags = {
  environment = "tst"
  managed_by  = "terraform"
}
