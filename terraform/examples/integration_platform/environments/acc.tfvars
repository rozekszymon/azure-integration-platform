# Non-secret settings for acc. Secrets come from the pipeline as TF_VAR_* variables,
# the subscription from the service connection (ARM_SUBSCRIPTION_ID).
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
