// Resource group vending: reads platform/projects.yaml and, for one environment, creates every resource group with
// the naming module (so the deployments derive exactly the same names), tags it with owner and cost center, and
// grants access per resource group, never on the subscription:
//
//   deployment identity  Contributor   creates and changes the resources inside, cannot touch locks or roles
//                                      outside the role catalogue (its RBAC Administrator condition)
//   plan identity        Terraform Plan Reader (Reader + read app settings) plans without write access
//   developer group      per developer_roles: Contributor in dev and tst, Reader in acc and prd
//
// The vending identity itself may only create resource groups and locks and assign Contributor or Reader to the
// identities and groups listed in its condition (scripts/setup/delegate-resource-group-vending.sh). It cannot
// delete a resource group.

locals {
  config = yamldecode(file(startswith(var.projects_file, "/") ? var.projects_file : "${path.module}/${var.projects_file}"))

  shared_in_env = contains(local.config.shared.environments, var.environment)
  projects      = { for name, project in local.config.projects : name => project if contains(project.environments, var.environment) }
}

module "shared_names" {
  source = "../../modules/basic/naming"

  workload       = "shared"
  environment    = var.environment
  location_short = var.location_short
}

module "workload_names" {
  source   = "../../modules/basic/naming"
  for_each = local.projects

  workload       = each.key
  environment    = var.environment
  location_short = var.location_short
}

module "application_names" {
  source = "../../modules/basic/naming"
  for_each = merge([
    for name, project in local.projects : {
      for application in try(project.applications, []) : "${name}/${application}" => { workload = name, application = application }
    }
  ]...)

  workload       = each.value.workload
  application    = each.value.application
  environment    = var.environment
  location_short = var.location_short
}

locals {
  // resource group name => the project entry it belongs to
  resource_groups = merge(
    local.shared_in_env ? {
      (module.shared_names.shared.resource_group) = { project = "shared", owner = local.config.shared.owner, cost_center = local.config.shared.cost_center, developers = try(local.config.shared.developers, null) }
    } : {},
    {
      for name, project in local.projects : module.workload_names[name].workload.resource_group => {
        project = name, owner = project.owner, cost_center = project.cost_center, developers = try(project.developers, null)
      }
    },
    {
      for key, names in module.application_names : names.application.resource_group => {
        project     = split("/", key)[0]
        owner       = local.projects[split("/", key)[0]].owner
        cost_center = local.projects[split("/", key)[0]].cost_center
        developers  = try(local.projects[split("/", key)[0]].developers, null)
      }
    },
  )

  // "<resource group>/<who>" => role assignment, keys known at plan time (names and keys only, no IDs)
  assignments = merge(
    { for name, group in local.resource_groups : "${name}/deployment" => { resource_group = name, principal_id = var.deployment_principal_id, role = "Contributor", principal_type = "ServicePrincipal" } },
    var.plan_principal_id == null ? {} : {
      for name, group in local.resource_groups : "${name}/plan" => { resource_group = name, principal_id = var.plan_principal_id, role = var.plan_role, principal_type = "ServicePrincipal" }
    },
    {
      for name, group in local.resource_groups : "${name}/developers" => {
        resource_group = name, principal_id = var.developer_groups[group.developers], role = var.developer_roles[var.environment], principal_type = "Group"
      } if group.developers != null && contains(keys(var.developer_groups), coalesce(group.developers, "-"))
    },
  )
}

module "role_catalogue" {
  source = "../../modules/basic/role_catalogue"
}

resource "azurerm_resource_group" "this" {
  for_each = local.resource_groups

  name     = each.key
  location = var.location
  tags = {
    environment = var.environment
    project     = each.value.project
    owner       = each.value.owner
    cost_center = each.value.cost_center
    managed_by  = "resource-group-vending"
  }
}

resource "azurerm_management_lock" "this" {
  for_each = contains(var.locked_environments, var.environment) ? local.resource_groups : {}

  name       = "cannot-delete"
  scope      = azurerm_resource_group.this[each.key].id
  lock_level = "CanNotDelete"
  notes      = "Set by the resource group vending pipeline. An Owner removes it before a project is deleted."
}

resource "azurerm_role_assignment" "this" {
  for_each = local.assignments

  scope                            = azurerm_resource_group.this[each.value.resource_group].id
  role_definition_name             = each.value.role
  principal_id                     = each.value.principal_id
  principal_type                   = each.value.principal_type
  skip_service_principal_aad_check = each.value.principal_type == "ServicePrincipal" ? true : null
  description                      = "Resource group vending (${each.key})"

  lifecycle {
    precondition {
      condition     = contains(module.role_catalogue.vending_role_names, each.value.role)
      error_message = "The vending pipeline assigns only ${join(" or ", module.role_catalogue.vending_role_names)} (role catalogue, vending_roles)."
    }
  }
}
