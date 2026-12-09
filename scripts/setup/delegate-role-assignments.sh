#!/usr/bin/env bash
# Gives a pipeline identity "Role Based Access Control Administrator" with the Microsoft condition
# "Constrain roles and principal types", built from the role catalogue
# (terraform/modules/basic/role_catalogue/roles.json):
#
#   - add role assignments:    only catalogue roles, only to Group or ServicePrincipal
#   - remove role assignments: only catalogue roles, only from Group or ServicePrincipal
#
# Microsoft docs: https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-principal-types
# Creates the assignment, or updates its condition when it exists. Run it again after a role is added to
# the catalogue. Needs Owner or User Access Administrator on the scope (the identity itself cannot change
# its condition).
#
#   SP_OBJECT_ID=<object id of the pipeline identity's service principal> \
#   SCOPE=/subscriptions/<subscription id> \
#   EXPECTED_TENANT_ID=<tenant id> \
#   ./scripts/setup/delegate-role-assignments.sh [--dry-run]
set -euo pipefail
cd "$(dirname "$0")/../.."

catalogue=terraform/modules/basic/role_catalogue/roles.json
rbac_admin=f58310d9-a9f6-439a-9e8d-f62e7b41a168 # Role Based Access Control Administrator
: "${SP_OBJECT_ID:?set SP_OBJECT_ID}" "${SCOPE:?set SCOPE, e.g. /subscriptions/<id>}" "${EXPECTED_TENANT_ID:?set EXPECTED_TENANT_ID}"
dry_run=${1:-}

tenant=$(az account show --query tenantId -o tsv)
[ "$tenant" = "$EXPECTED_TENANT_ID" ] || { echo "Signed in to another tenant: run az login for the right one." >&2; exit 1; }

# The GUIDs in the catalogue must match Azure's built-in roles (a typo would allow the wrong role).
ids=()
while IFS=$'\t' read -r name id; do
  actual=$(az role definition list --name "$name" --query "[0].name" -o tsv)
  [ "$actual" = "$id" ] || { echo "Role '$name' has id '$actual' in Azure, '$id' in $catalogue." >&2; exit 1; }
  ids+=("$id")
done < <(jq -r '.roles | to_entries[] | [.key, .value.id] | @tsv' "$catalogue")

roles=$(IFS=,; echo "${ids[*]}" | sed 's/,/, /g')
types=$(jq -r '[.principal_types[] | "'"'"'" + . + "'"'"'"] | join(", ")' "$catalogue")
condition="((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR (@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @Request[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {$types})) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR (@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @Resource[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {$types}))"
description="Pipeline: assign and remove only the ${#ids[@]} roles of the role catalogue, for groups and service principals"

echo "Condition (${#ids[@]} roles, principal types $types):"
echo "$condition"
[ "$dry_run" = --dry-run ] && exit 0

existing=$(az role assignment list --assignee "$SP_OBJECT_ID" --scope "$SCOPE" --role "$rbac_admin" --query "[?scope=='$SCOPE'] | [0]" -o json)
if [ -z "$existing" ] || [ "$existing" = null ]; then
  az role assignment create --assignee-object-id "$SP_OBJECT_ID" --assignee-principal-type ServicePrincipal \
    --role "$rbac_admin" --scope "$SCOPE" --description "$description" \
    --condition "$condition" --condition-version 2.0 -o none
  echo "Created the conditional Role Based Access Control Administrator assignment."
else
  jq --arg c "$condition" --arg d "$description" '.condition = $c | .conditionVersion = "2.0" | .description = $d' <<<"$existing" > "${TMPDIR:-/tmp}/rbac-admin.json"
  az role assignment update --role-assignment "@${TMPDIR:-/tmp}/rbac-admin.json" -o none
  echo "Updated the condition of the existing Role Based Access Control Administrator assignment."
fi

# The identity must not hold a role that can assign roles without this condition.
risky=$(az role assignment list --assignee "$SP_OBJECT_ID" --all --include-inherited \
  --query "[?roleDefinitionName=='Owner' || roleDefinitionName=='User Access Administrator' || (roleDefinitionName=='Role Based Access Control Administrator' && condition==null)].[roleDefinitionName, scope]" -o tsv)
if [ -n "$risky" ]; then
  echo "WARNING: the identity can still assign any role through:" >&2
  echo "$risky" >&2
  exit 2
fi
echo "Check passed: no Owner, User Access Administrator or unconditioned RBAC Administrator on this identity."
