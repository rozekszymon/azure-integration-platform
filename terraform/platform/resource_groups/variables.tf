variable "subscription_id" {
  type        = string
  description = "Subscription of the environment. Null falls back to ARM_SUBSCRIPTION_ID from the service connection."
  default     = null
}

variable "environment" {
  type        = string
  description = "Environment this run creates resource groups for: dev, tst, acc or prd."
}

variable "location" {
  type        = string
  description = "Azure region of the resource groups."
  default     = "westeurope"
}

variable "location_short" {
  type        = string
  description = "Region code in the names, the same as in the deployments (naming module)."
  default     = "weu"
}

variable "projects_file" {
  type        = string
  description = "The projects file. Relative paths start at this root module."
  default     = "../../../platform/projects.yaml"
}

variable "deployment_principal_id" {
  type        = string
  description = "Object ID of the environment's deployment (apply) identity. Gets Contributor on each resource group, nothing on the subscription."
}

variable "plan_principal_id" {
  type        = string
  description = "Object ID of the environment's plan identity. Gets plan_role on each resource group. Null when plan and apply share one identity."
  default     = null
}

variable "developer_groups" {
  type        = map(string)
  description = "Object IDs of the Entra groups behind the developers keys of the projects file. A key without an ID gets no assignment. Kept out of the repository (pipeline variable group)."
  default     = {}
}

variable "developer_roles" {
  type        = map(string)
  description = "Role of the developer group per environment. Developers build in dev and tst and read in acc and prd; production changes go through the pipeline."
  default = {
    dev = "Contributor"
    tst = "Contributor"
    acc = "Reader"
    prd = "Reader"
  }
}

variable "locked_environments" {
  type        = list(string)
  description = "Environments whose resource groups get a CanNotDelete lock. Delete a project there by removing the lock first (Owner)."
  default     = ["acc", "prd"]
}

variable "plan_role" {
  type        = string
  description = "Role of the plan identity on each resource group. Reader alone fails terraform plan once App Service or Function Apps exist (403 on sites/config/list), so the default is the custom Terraform Plan Reader from the role catalogue (created by scripts/setup/delegate-resource-group-vending.sh)."
  default     = "Terraform Plan Reader"
}
