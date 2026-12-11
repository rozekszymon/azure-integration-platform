#!/usr/bin/env bash
# Puts a CanNotDelete lock on the resource groups of a production-like environment (acc, prd).
# Run by the subscription owner, NOT by the pipeline: creating or deleting locks needs
# Microsoft.Authorization/locks/*, which only Owner and User Access Administrator have, and the pipeline
# identity deliberately has neither (docs/security/role-assignments.md).
# https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/lock-resources#who-can-create-or-delete-locks
#
# While the lock is set, nothing in the group can be deleted, including role assignments, so a Terraform
# change that replaces or removes a resource fails. Remove the lock (--remove), apply, lock again.
#
#   EXPECTED_TENANT_ID=<tenant id> ./scripts/setup/lock-resource-groups.sh rg-orders-prd-weu rg-integration-prd-weu
#   EXPECTED_TENANT_ID=<tenant id> ./scripts/setup/lock-resource-groups.sh --remove rg-orders-prd-weu
set -euo pipefail
: "${EXPECTED_TENANT_ID:?set EXPECTED_TENANT_ID}"
lock_name=owner-cannotdelete
remove=false
[ "${1:-}" = --remove ] && { remove=true; shift; }
[ $# -gt 0 ] || { echo "usage: $0 [--remove] <resource group>..." >&2; exit 1; }

tenant=$(az account show --query tenantId -o tsv)
[ "$tenant" = "$EXPECTED_TENANT_ID" ] || { echo "Signed in to another tenant: run az login for the right one." >&2; exit 1; }
echo "Subscription: $(az account show --query name -o tsv)"

for rg in "$@"; do
  if $remove; then
    az lock delete --name "$lock_name" --resource-group "$rg" -o none
    echo "Removed $lock_name from $rg."
  else
    az lock create --name "$lock_name" --resource-group "$rg" --lock-type CanNotDelete \
      --notes "Set by the subscription owner. Remove with scripts/setup/lock-resource-groups.sh --remove." -o none
    echo "Locked $rg (CanNotDelete)."
  fi
done
