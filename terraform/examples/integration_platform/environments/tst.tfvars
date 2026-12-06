# Non-secret settings for tst. Secrets come from the pipeline as TF_VAR_* variables,
# the subscription from the service connection (ARM_SUBSCRIPTION_ID).
environment    = "tst"
workload       = "orders"
location       = "westeurope"
location_short = "weu"
name_suffix    = "01"

developer_group_object_ids = []

tags = {
  environment = "tst"
  managed_by  = "terraform"
}
