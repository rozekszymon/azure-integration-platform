# Role catalogue

The only Azure roles the modules in this repository assign, and the principal types that may receive them.
It has no resources: modules call it and check their roles with a precondition, and
[`scripts/setup/delegate-role-assignments.sh`](../../../../scripts/setup/delegate-role-assignments.sh) builds the
pipeline identity's *Role Based Access Control Administrator* condition from the same `roles.json`. So a module
fails at `terraform plan` for a role that Azure would refuse at apply time anyway.

Why and how: [docs/security/role-assignments.md](../../../../docs/security/role-assignments.md).

## Add a role

1. Add it to `roles.json` with its built-in role definition GUID and what it is used for.
2. Run `scripts/setup/delegate-role-assignments.sh` for every environment (needs Owner or User Access Administrator).
3. Use the role in a module.

## Usage

```hcl
module "role_catalogue" {
  source = "../../basic/role_catalogue"
}

resource "azurerm_role_assignment" "example" {
  # ...
  lifecycle {
    precondition {
      condition     = contains(module.role_catalogue.role_names, var.role_name)
      error_message = "Role ${var.role_name} is not in the role catalogue."
    }
  }
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |

## Outputs

| Name | Description |
| ---- | ----------- |
| connections | Declared connections: target kind => what the identity may do => roles it takes (all from the catalogue). |
| principal\_types | Principal types that may receive a role: Group and ServicePrincipal, never User. |
| role\_ids | Role definition GUIDs of the assignable roles. |
| role\_names | Names of the assignable roles. |
| roles | Assignable roles: name => { id, used\_for }. The id is the built-in role definition GUID. |
| service\_bus\_scope\_patterns | Full ARM resource ID patterns for Service Bus role assignments. |
| vending\_role\_names | Roles the resource group vending pipeline may assign on a resource group (Contributor, Reader). |
<!-- END_TF_DOCS -->
