#!/usr/bin/env bash
# Bash version of assign-security-policies.ps1: assigns the built-in Azure Policy definitions of the security-first
# standard (security-policies.json) with effect Audit first, then Deny. Needs az and jq.
#
#   EXPECTED_TENANT_ID=<tenant> SCOPE=/subscriptions/<id> EFFECT=Audit ./scripts/setup/assign-security-policies.sh [--remove|--dry-run]
set -euo pipefail
cd "$(dirname "$0")"
: "${EXPECTED_TENANT_ID:?set EXPECTED_TENANT_ID}" "${SCOPE:?set SCOPE}"
effect=${EFFECT:-Audit}
mode=${1:-}
[ "$(az account show --query tenantId -o tsv)" = "$EXPECTED_TENANT_ID" ] || { echo "Signed in to another tenant." >&2; exit 1; }

i=0
while IFS=$'\t' read -r display why; do
  i=$((i + 1)); name=$(printf 'sec-first-%02d' "$i")
  if [ "$mode" = --remove ]; then az policy assignment delete --name "$name" --scope "$SCOPE" -o none 2>/dev/null || true; echo "Removed $name"; continue; fi
  def=$(az policy definition list --query "[?displayName=='$display'] | [0]" -o json)
  [ "$def" != null ] && [ -n "$def" ] || { echo "Built-in policy not found: '$display'" >&2; exit 1; }
  params='{}'
  jq -e --arg e "$effect" '.parameters.effect.allowedValues // [] | index($e)' <<<"$def" >/dev/null && params=$(jq -nc --arg e "$effect" '{effect:{value:$e}}')
  echo "$name  $display  params=$params  ($why)"
  [ "$mode" = --dry-run ] && continue
  az policy assignment create --name "$name" --display-name "Security first: $display" \
    --policy "$(jq -r .name <<<"$def")" --scope "$SCOPE" --params "$params" -o none
done < <(jq -r '.policies[] | [.displayName, .why] | @tsv' security-policies.json)
