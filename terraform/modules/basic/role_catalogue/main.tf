// Role catalogue: the only roles the modules in this repository may assign, and to which principal types.
// It mirrors the condition on the pipeline identity's "Role Based Access Control Administrator" role
// (scripts/setup/delegate-role-assignments.sh builds that condition from the same roles.json), so a module
// fails at plan time for a role that Azure would refuse at apply time anyway.
// No resources: call it from a module and check roles with a precondition.

locals {
  catalogue = jsondecode(file("${path.module}/roles.json"))
}
