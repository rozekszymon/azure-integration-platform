#!/usr/bin/env bash
# Sets up the identity of the resource group vending pipeline (terraform/platform/resource_groups) with the least it
# needs on the subscription:
#
#   - custom role "Resource Group Vendor": read and create resource groups, set locks. No resourceGroups/delete:
#     the pipeline cannot remove a project, an Owner does.
#   - "Role Based Access Control Administrator" with a condition: assign and remove only the vending roles of the role
#     catalogue (Contributor, Reader), only to Group or ServicePrincipal, only to the principals in ALLOWED_PRINCIPAL_IDS
#     (the environments' deployment and plan identities and the developer groups), never to itself.
#   - "Storage Blob Data Contributor" on the state container (STATE_SCOPE): the pipeline keeps its own state there.
#
# The pipeline then creates resource groups and gives the deployment identity Contributor on each of them, so that
# identity no longer needs Contributor on the subscription. Run it again when a developer group or identity is added.
# Needs Owner or User Access Administrator on the subscription.
#
#   SP_OBJECT_ID=<object id of the vending identity's service principal> \
#   SCOPE=/subscriptions/<subscription id> \
#   EXPECTED_TENANT_ID=<tenant id> \
#   ALLOWED_PRINCIPAL_IDS=<deployment sp>,<plan sp>,<developer group>,... \
#   STATE_SCOPE=<resource id of the tfstate container> \
#   ./scripts/setup/delegate-resource-group-vending.sh [--dry-run]
#
# Microsoft docs: https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-specific-groups-or-users
set -euo pipefail
cd "$(dirname "$0")/../.."

catalogue=terraform/modules/basic/role_catalogue/roles.json
rbac_admin=f58310d9-a9f6-439a-9e8d-f62e7b41a168 # Role Based Access Control Administrator
role_name="Resource Group Vendor"
: "${SP_OBJECT_ID:?set SP_OBJECT_ID}" "${SCOPE:?set SCOPE, e.g. /subscriptions/<id>}"
: "${EXPECTED_TENANT_ID:?set EXPECTED_TENANT_ID}" "${ALLOWED_PRINCIPAL_IDS:?set ALLOWED_PRINCIPAL_IDS (comma separated)}"
: "${STATE_SCOPE:?set STATE_SCOPE, e.g. <storage account id>/blobServices/default/containers/tfstate}"
state_role="Storage Blob Data Contributor"
dry_run=${1:-}

tenant=$(az account show --query tenantId -o tsv)
[ "$tenant" = "$EXPECTED_TENANT_ID" ] || { echo "Signed in to another tenant: run az login for the right one." >&2; exit 1; }

# Creates or updates a custom role at $SCOPE from a definition in the create format and prints its id.
# update expects the full definition as az role definition list returns it (roleName, permissions...),
# not the create format: start from the existing role and overwrite its fields.
ensure_custom_role() { # <name> <definition json>
  local name=$1 definition=$2 file="${TMPDIR:-/tmp}/custom-role.json"
  if [ -z "$(az role definition list --custom-role-only true --name "$name" --scope "$SCOPE" --query "[0].name" -o tsv)" ]; then
    az role definition create --role-definition "$definition" -o none
    echo "Created the custom role $name." >&2
  else
    az role definition list --custom-role-only true --name "$name" --scope "$SCOPE" --query "[0]" -o json |
      jq --argjson d "$definition" '.roleName = $d.Name | .description = $d.Description
        | .assignableScopes = $d.AssignableScopes
        | .permissions = [{actions: $d.Actions, notActions: [], dataActions: [], notDataActions: []}]' > "$file"
    az role definition update --role-definition "@$file" -o none
    echo "Updated the custom role $name." >&2
  fi
  for _ in 1 2 3 4 5 6; do # a new role definition takes a moment to show up
    id=$(az role definition list --custom-role-only true --name "$name" --scope "$SCOPE" --query "[0].name" -o tsv)
    [ -n "$id" ] && { echo "$id"; return; }
    sleep 10
  done
  echo "Could not read the id of the custom role $name." >&2; exit 1
}

# Built-in vending roles must have the id in the catalogue; custom ones are created here first.
ids=()
while IFS=$'\t' read -r name id custom; do
  if [ "$custom" = true ]; then
    custom_definition=$(jq --arg name "$name" --arg scope "$SCOPE" '.vending_roles[$name] | {
      Name: $name, Description: .used_for, Actions: .actions,
      NotActions: [], DataActions: [], NotDataActions: [], AssignableScopes: [$scope]
    }' "$catalogue")
    if [ "$dry_run" = --dry-run ]; then
      echo "Custom vending role $name:"; echo "$custom_definition"; id="<id of $name>"
    else
      id=$(ensure_custom_role "$name" "$custom_definition")
    fi
  else
    actual=$(az role definition list --name "$name" --query "[0].name" -o tsv)
    [ "$actual" = "$id" ] || { echo "Role '$name' has id '$actual' in Azure, '$id' in $catalogue." >&2; exit 1; }
  fi
  ids+=("$id")
done < <(jq -r '.vending_roles | to_entries[] | [.key, (.value.id // "-"), (.value.custom // false | tostring)] | @tsv' "$catalogue")
roles=$(IFS=,; echo "${ids[*]}" | sed 's/,/, /g')
principals=$(tr -d ' ' <<<"$ALLOWED_PRINCIPAL_IDS" | sed 's/,/, /g')
grep -qi "$SP_OBJECT_ID" <<<"$principals" && { echo "ALLOWED_PRINCIPAL_IDS must not contain the vending identity itself." >&2; exit 1; }

check() { # <Request|Resource>
  echo "@$1[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @$1[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {'Group', 'ServicePrincipal'} AND @$1[Microsoft.Authorization/roleAssignments:PrincipalId] ForAnyOfAnyValues:GuidEquals {$principals}"
}
condition="((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR ($(check Request))) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR ($(check Resource)))"
description="Resource group vending: assign and remove only ${#ids[@]} vending roles, only for the listed identities and groups"

definition=$(jq -n --arg name "$role_name" --arg scope "$SCOPE" '{
  Name: $name,
  Description: "Create resource groups and set locks. Cannot delete resource groups or change anything inside them.",
  Actions: [
    "Microsoft.Resources/subscriptions/read",
    "Microsoft.Resources/subscriptions/resourceGroups/read",
    "Microsoft.Resources/subscriptions/resourceGroups/write",
    "Microsoft.Authorization/locks/read",
    "Microsoft.Authorization/locks/write",
    "Microsoft.Authorization/locks/delete",
    "Microsoft.Authorization/roleAssignments/read"
  ],
  NotActions: [], DataActions: [], NotDataActions: [],
  AssignableScopes: [$scope]
}')

echo "Custom role $role_name:"; echo "$definition"
echo "Condition (${#ids[@]} roles, principals $principals):"; echo "$condition"
[ "$dry_run" = --dry-run ] && exit 0

ensure_custom_role "$role_name" "$definition" > /dev/null
for attempt in 1 2 3 4 5 6; do # a new custom role takes a moment to become assignable
  az role assignment create --assignee-object-id "$SP_OBJECT_ID" --assignee-principal-type ServicePrincipal \
    --role "$role_name" --scope "$SCOPE" -o none 2>/dev/null && break
  [ "$attempt" = 6 ] && { echo "Could not assign $role_name." >&2; exit 1; }
  sleep 10
done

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

# The pipeline's own state: data access on the state container only, nothing on the account.
az role assignment create --assignee-object-id "$SP_OBJECT_ID" --assignee-principal-type ServicePrincipal \
  --role "$state_role" --scope "$STATE_SCOPE" -o none
echo "Assigned $state_role on the state container."

# Nothing else may let the vending identity assign roles or delete resource groups.
unconditioned=$(az role assignment list --assignee "$SP_OBJECT_ID" --all --include-inherited \
  --query "[?condition==null && roleDefinitionName!='$role_name' && !(roleDefinitionName=='$state_role' && scope=='$STATE_SCOPE')].[roleDefinitionName, scope]" -o tsv)
if [ -n "$unconditioned" ]; then
  echo "WARNING: the vending identity holds other roles without a condition; remove them:" >&2
  echo "$unconditioned" >&2
  exit 2
fi
echo "Check passed: the vending identity holds only $role_name, the conditioned RBAC Administrator and $state_role on the state container."
