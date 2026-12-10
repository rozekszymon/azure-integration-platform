# Non-secret settings for prd. Secrets come from the pipeline as TF_VAR_* variables,
# the subscription from the service connection (ARM_SUBSCRIPTION_ID).
environment    = "prd"
workload       = "orders"
location       = "westeurope"
location_short = "weu"
name_suffix    = "01"

developer_group_object_ids = []

# Three instances, one per availability zone. Decide before the first deployment: enabling it later replaces the plan.
production_zone_redundant = true

tags = {
  environment = "prd"
  managed_by  = "terraform"
}
