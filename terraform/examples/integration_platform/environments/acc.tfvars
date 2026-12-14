# Settings for acc. There are no secrets: every connection uses a managed identity,
# and the subscription comes from the service connection (ARM_SUBSCRIPTION_ID).
environment    = "acc"
workload       = "orders"
location       = "westeurope"
location_short = "weu"
name_suffix    = "01"

developer_group_object_ids = []

tags = {
  environment = "acc"
  managed_by  = "terraform"
}
