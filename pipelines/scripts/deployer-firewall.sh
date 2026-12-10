#!/usr/bin/env bash
# Opens or closes the firewalls of a root module for this pipeline agent's public IP.
#
#   deployer-firewall.sh open        adds the agent IP to every firewall in the `deployer_firewalls` output
#   deployer-firewall.sh close       removes it again (run it in an always-run cleanup step)
#   deployer-firewall.sh open-scm    allows the agent IP on the SCM (Kudu) site of every app in `deployer_scm_sites`
#   deployer-firewall.sh close-scm   removes that rule again
#
# `deployer_firewalls` is a list of resource IDs (storage accounts and Key Vaults), `deployer_scm_sites` a list of
# Function App IDs, both read from the current state, so a firewall created in this run is not opened. Open the
# SCM sites after `terraform apply`: an apply that changes an app's site config resets its SCM rules. Run from the
# root module directory after `terraform init`, signed in with az. Needs a public network path: it does nothing for
# a service whose public network access is disabled. Production deployments should use an agent inside the virtual
# network instead (docs/networking.md).
set -euo pipefail

action=${1:?usage: deployer-firewall.sh open|close|open-scm|close-scm}
ip_file=${DEPLOYER_IP_FILE:-${RUNNER_TEMP:-/tmp}/deployer-ip}
scm_rule=deployer-agent

case "$action" in
  open | close) output=deployer_firewalls ;;
  open-scm | close-scm) output=deployer_scm_sites ;;
  *) echo "usage: deployer-firewall.sh open|close|open-scm|close-scm" >&2; exit 2 ;;
esac

ids=$(terraform output -json "$output" 2>/dev/null || echo '[]')
ids=$(jq -r '(. // []) | .[]' <<<"$ids")
if [ -z "$ids" ]; then
  echo "No $output in the state: nothing to $action."
  exit 0
fi

case "$action" in
  open | open-scm) curl -fsS --retry 3 https://api.ipify.org > "$ip_file" ;;
esac
if [ "$action" != close-scm ]; then
  [ -s "$ip_file" ] || { echo "No agent IP recorded: nothing to $action."; exit 0; }
  ip=$(cat "$ip_file")
fi

status=0
while read -r id; do
  [ -z "$id" ] && continue
  group=$(cut -d/ -f5 <<<"$id")
  name=$(cut -d/ -f9 <<<"$id")
  case "$(cut -d/ -f7-8 <<<"$id" | tr '[:upper:]' '[:lower:]'):$action" in
    microsoft.storage/storageaccounts:open)
      az storage account network-rule add -g "$group" --account-name "$name" --ip-address "$ip" -o none </dev/null ;;
    microsoft.storage/storageaccounts:close)
      az storage account network-rule remove -g "$group" --account-name "$name" --ip-address "$ip" -o none </dev/null || status=1 ;;
    microsoft.keyvault/vaults:open)
      az keyvault network-rule add -g "$group" --name "$name" --ip-address "$ip/32" -o none </dev/null ;;
    microsoft.keyvault/vaults:close)
      az keyvault network-rule remove -g "$group" --name "$name" --ip-address "$ip/32" -o none </dev/null || status=1 ;;
    microsoft.web/sites:open-scm)
      az functionapp config access-restriction add -g "$group" -n "$name" --scm-site true --rule-name "$scm_rule" \
        --action Allow --ip-address "$ip/32" --priority 100 -o none </dev/null ;;
    microsoft.web/sites:close-scm)
      # Nothing to remove when open-scm never ran (e.g. apply failed first).
      rules=$(az functionapp config access-restriction show -g "$group" -n "$name" \
        --query "length(scmIpSecurityRestrictions[?name=='$scm_rule'])" -o tsv </dev/null) || { status=1; continue; }
      [ "$rules" = 0 ] && { echo "close-scm: no agent rule on $name"; continue; }
      az functionapp config access-restriction remove -g "$group" -n "$name" --scm-site true --rule-name "$scm_rule" \
        -o none </dev/null || status=1 ;;
    *)
      echo "Skipping unsupported resource type for $action: $id"; continue ;;
  esac
  echo "$action: $name"
done <<<"$ids"

case "$action" in
  # Firewall and access restriction changes take a short while to apply.
  open | open-scm) sleep "${DEPLOYER_FIREWALL_WAIT:-30}" ;;
esac
exit $status
