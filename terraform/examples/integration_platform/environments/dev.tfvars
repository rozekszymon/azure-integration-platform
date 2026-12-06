# Non-secret settings for dev. Secrets come from the pipeline as TF_VAR_* variables,
# the subscription from the service connection (ARM_SUBSCRIPTION_ID).
environment    = "dev"
workload       = "orders"
location       = "westeurope"
location_short = "weu"
name_suffix    = "01"

developer_group_object_ids = [] # Entra ID group object IDs that may manage dev secrets

tags = {
  environment = "dev"
  managed_by  = "terraform"
}
