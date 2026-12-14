#!/usr/bin/env bash
# Checks that the Bicep naming functions (bicep/modules/basic/naming/naming.bicep) return exactly the same
# names as the Terraform naming module (terraform/modules/basic/naming) for a set of inputs.
# Runs offline: terraform console + bicep console, no Azure login. Needs terraform, bicep and jq.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
tf_dir="$root/terraform/modules/basic/naming"
bicep_file="$root/bicep/modules/basic/naming/naming.bicep"

# Bicep console cannot import files: feed it the function bodies without comments, decorators and types.
funcs="$(awk '/^\/\//{next} /^@/{next} /^type /{skip=1} skip&&/^}/{skip=0;next} skip{next} {print}' "$bicep_file" |
  sed -E 's/\) (Shared|Workload|Application)Names =>/) object =>/')"

# workload application environment location_short suffix
cases=(
  "orders publisher dev weu -"
  "orders subscriber prd weu 01"
  "crm systemapi tst - -"
  "erpsystems integration acc neu 001"
)

trap 'rm -rf "$tf_dir/.terraform" "$tf_dir/.terraform.lock.hcl"' EXIT
terraform -chdir="$tf_dir" init -backend=false -input=false >/dev/null

fail=0
for c in "${cases[@]}"; do
  read -r w a e l s <<<"$c"
  [ "$l" = "-" ] && l=""
  [ "$s" = "-" ] && s=""

  tf="$(echo 'jsonencode({shared=local.shared,workload=local.workload,application=local.application})' |
    terraform -chdir="$tf_dir" console -var "workload=$w" -var "application=$a" -var "environment=$e" \
      -var "location_short=$l" -var "suffix=$s" | jq -r . |
    jq -S '{shared:{resourceGroup:.shared.resource_group,logAnalyticsWorkspace:.shared.log_analytics_workspace,serviceBusNamespace:.shared.service_bus_namespace,apiManagement:.shared.api_management,virtualNetwork:.shared.virtual_network},workload:{resourceGroup:.workload.resource_group,appServicePlan:.workload.app_service_plan},application:{resourceGroup:.application.resource_group,functionApp:.application.function_app,applicationInsights:.application.application_insights,userAssignedIdentity:.application.user_assigned_identity,keyVault:.application.key_vault,storageAccount:.application.storage_account}}')"

  bicep_out="$(printf '%s\nstring({ shared: sharedNames(%s, %s, %s, %s), workload: workloadNames(%s, %s, %s), application: applicationNames(%s, %s, %s, %s, %s) })\n' \
    "$funcs" "'shared'" "'$e'" "'$l'" "'$s'" "'$w'" "'$e'" "'$l'" "'$w'" "'$a'" "'$e'" "'$l'" "'$s'" |
    bicep console 2>&1 | tail -1)"
  bicep_json="$(echo "$bicep_out" | sed -E "s/^'(.*)'$/\1/" | jq -S .)"

  if [ "$tf" = "$bicep_json" ]; then
    echo "OK   $c"
  else
    echo "DIFF $c"
    diff <(echo "$tf") <(echo "$bicep_json") || true
    fail=1
  fi
done

[ "$fail" -eq 0 ] && echo "Naming parity OK: Terraform and Bicep return the same names." || exit 1
