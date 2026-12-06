# Example: integration platform in three layers

* **shared** (`integration_landing_zone`): Log Analytics, Application Insights, RBAC Key Vault, Service Bus with an `orders` topic, workload identity
* **workload** (`workload_base`): resource group + App Service plan, B1 in dev/tst and P1v3 in acc/prd
* **application** (`function_app_stack` x2):
  * `publisher` sends to the `orders` topic (Data Sender on that topic only) and uses the shared Key Vault
  * `subscriber` owns the `orders-subscriber` subscription with a SQL filter (Data Receiver on that subscription only), a storage table and its own Key Vault with a secret
* `naming` produces all names

In real projects each layer is usually a separate root module with its own state and pipeline.

## Run it

Settings per environment are in `environments/<env>.tfvars`. State goes to an `azurerm` backend whose
location you pass at init (the pipelines do the same):

```bash
export ARM_SUBSCRIPTION_ID=<subscription id>   # or set subscription_id in a local terraform.tfvars
terraform init \
  -backend-config="resource_group_name=<state resource group>" \
  -backend-config="storage_account_name=<state storage account>" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=integration-platform-dev.tfstate" \
  -backend-config="use_azuread_auth=true"
terraform plan -var-file=environments/dev.tfvars -out=tfplan
terraform apply tfplan
```

## Deploy it with a pipeline

[pipelines/](../../../pipelines) has a GitHub Actions workflow and an Azure DevOps pipeline for this
example: plan per environment, approval, apply, then deploy the publisher and subscriber code to the
function apps named by `publisher_function_app_name` and `subscriber_function_app_name`.

## Test without Azure

`tests/plan.tftest.hcl` plans the whole example for dev and prd against a mocked azurerm provider:

```bash
terraform init -backend=false
terraform test
```
