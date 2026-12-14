#!/usr/bin/env bash
# Every role a Terraform module or example assigns must be in the role catalogue
# (terraform/modules/basic/role_catalogue/roles.json). The pipeline identity's condition is built from the
# same file (scripts/setup/delegate-role-assignments.sh), so a role missing here would be refused by Azure.
# Roles that callers choose are checked at plan time by preconditions; this check covers the fixed ones.
set -euo pipefail
cd "$(dirname "$0")/.."
catalogue=terraform/modules/basic/role_catalogue/roles.json
allowed=$(jq -r '.roles | keys[]' "$catalogue")
pattern='"(Azure Service Bus|Key Vault|Storage|Monitoring|Azure Event|EventGrid|App Configuration|AcrPull|Owner|Contributor|Reader|User Access|Role Based)[A-Za-z ]*(Owner|Contributor|Reader|Sender|Receiver|User|Officer|Publisher|Administrator)?"'
status=0
while IFS=: read -r file role; do
  role=${role//\"/}
  if ! grep -Fxq "$role" <<<"$allowed"; then
    echo "::error file=$file::role \"$role\" is not in the role catalogue ($catalogue)"
    status=1
  fi
done < <(grep -rEo --include=*.tf "(role_definition_name|role) *= *$pattern|\[$pattern" terraform/modules terraform/examples \
  | sed -E 's/^([^:]+):.*("[^"]+").*/\1:\2/')
# The resource group vending root assigns only the vending roles (Contributor, Reader on a resource group).
vending=$(jq -r '.vending_roles | keys[]' "$catalogue")
while IFS=: read -r file role; do
  role=${role//\"/}
  if ! grep -Fxq "$role" <<<"$vending"; then
    echo "::error file=$file::role \"$role\" is not in vending_roles of the role catalogue ($catalogue)"
    status=1
  fi
done < <(grep -rEo --include=*.tf "(role_definition_name|role) *= *$pattern" terraform/platform \
  | sed -E 's/^([^:]+):.*("[^"]+").*/\1:\2/')
[ $status -eq 0 ] && echo "Role catalogue OK: $(wc -l <<<"$allowed") roles for $(jq -r '.principal_types | join(" and ")' "$catalogue")."
exit $status
