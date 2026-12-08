#!/usr/bin/env bash
# Opens or closes the data-plane firewalls of a root module for this pipeline agent's public IP.
#
#   deployer-firewall.sh open    adds the agent IP to every firewall in the `deployer_firewalls` output
#   deployer-firewall.sh close   removes it again (run it in an always-run cleanup step)
#
# `deployer_firewalls` is a list of resource IDs (storage accounts and Key Vaults) read from the current
# state, so a firewall created in this run is not opened. Run from the root module directory after
# `terraform init`, signed in with az. Needs a public network path: it does nothing for a service whose
# public network access is disabled (private endpoints only). Production deployments should use an agent
# inside the virtual network instead (docs/networking.md).
set -euo pipefail

action=${1:?usage: deployer-firewall.sh open|close}
ip_file=${DEPLOYER_IP_FILE:-${RUNNER_TEMP:-/tmp}/deployer-ip}

ids=$(terraform output -json deployer_firewalls 2>/dev/null || echo '[]')
ids=$(jq -r '(. // []) | .[]' <<<"$ids")
if [ -z "$ids" ]; then
  echo "No deployer_firewalls in the state: nothing to $action."
  exit 0
fi

if [ "$action" = open ]; then
  curl -fsS --retry 3 https://api.ipify.org > "$ip_file"
fi
[ -s "$ip_file" ] || { echo "No agent IP recorded: nothing to $action."; exit 0; }
ip=$(cat "$ip_file")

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
    *)
      echo "Skipping unsupported resource type: $id"; continue ;;
  esac
  echo "$action: $name"
done <<<"$ids"

if [ "$action" = open ]; then
  # Firewall changes take a short while to apply on the data plane.
  sleep "${DEPLOYER_FIREWALL_WAIT:-30}"
fi
exit $status
