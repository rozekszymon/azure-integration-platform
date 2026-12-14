// Plans the vending root against a mocked provider: names, tags, roles per resource group, locks.
mock_provider "azurerm" {}

variables {
  subscription_id         = "00000000-0000-0000-0000-000000000000"
  deployment_principal_id = "11111111-1111-1111-1111-111111111111"
  plan_principal_id       = "22222222-2222-2222-2222-222222222222"
  developer_groups        = { orders = "33333333-3333-3333-3333-333333333333" }
}

run "dev_gets_the_same_names_as_the_deployment" {
  command = plan

  variables {
    environment = "dev"
  }

  assert {
    condition     = toset(keys(output.resource_groups)) == toset(["rg-shared-dev-weu", "rg-orders-dev-weu", "rg-orders-publisher-dev-weu", "rg-orders-subscriber-dev-weu"])
    error_message = "The vending pipeline must create the resource groups the example deployment expects (naming module)."
  }

  assert {
    condition     = output.role_assignments["rg-orders-dev-weu/deployment"] == "Contributor" && output.role_assignments["rg-orders-dev-weu/plan"] == "Terraform Plan Reader"
    error_message = "The deployment identity gets Contributor and the plan identity Terraform Plan Reader, per resource group."
  }

  assert {
    condition     = output.role_assignments["rg-orders-publisher-dev-weu/developers"] == "Contributor" && !contains(keys(output.role_assignments), "rg-shared-dev-weu/developers")
    error_message = "Developers build in dev in their own project's resource groups; a key without a group ID gets nothing."
  }

  assert {
    condition     = alltrue([for name, group in azurerm_resource_group.this : group.tags.owner != "" && group.tags.cost_center != ""])
    error_message = "Every resource group carries owner and cost_center tags."
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 0
    error_message = "dev is not locked: it is rebuilt."
  }
}

run "prd_is_locked_and_read_only_for_developers" {
  command = plan

  variables {
    environment = "prd"
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 4
    error_message = "Every prd resource group gets a CanNotDelete lock."
  }

  assert {
    condition     = output.role_assignments["rg-orders-subscriber-prd-weu/developers"] == "Reader"
    error_message = "Developers only read in prd; changes go through the pipeline."
  }
}

run "an_environment_a_project_does_not_list_gets_nothing" {
  command = plan

  variables {
    environment   = "dev"
    projects_file = "tests/projects-prd-only.yaml"
  }

  assert {
    condition     = keys(output.resource_groups) == ["rg-shared-dev-weu"]
    error_message = "A project listed only for prd gets no dev resource groups."
  }
}
