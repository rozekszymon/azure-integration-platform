#!/usr/bin/env bash
# Sample load on the integration platform: the publisher function sends <count> orders to the
# "orders" topic, the subscriber function drains "orders-subscriber" into a storage table.
# Reports send time, drain time (throughput), dead letters and end-to-end latency from App Insights.
#
# Usage:  terraform -chdir=terraform/examples/integration_platform output -json > outputs.json
#         tools/loadtest/servicebus-load.sh outputs.json [count=10000] [parallel=10]
# Needs:  az (logged in, Reader on the resource groups + function key access), jq, curl.
set -euo pipefail

outputs=${1:?Pass the path of terraform output -json}
count=${2:-10000}
parallel=${3:-10}
now() { python3 -c "import time; print(time.time())"; }  # portable (macOS date has no %N)
out() { jq -er --arg k "$1" '.[$k] | if type == "object" then .value else . end' "$outputs"; }

publisher=$(out publisher_function_app_name)
publisher_rg=$(out publisher_resource_group_name)
subscriber=$(out subscriber_function_app_name)
subscriber_rg=$(out subscriber_resource_group_name)
shared_rg=$(out shared_resource_group_name)
namespace=$(out service_bus_fully_qualified_namespace | cut -d. -f1)

host=$(az functionapp show -g "$publisher_rg" -n "$publisher" --query defaultHostName -o tsv)
key=$(az functionapp function keys list -g "$publisher_rg" -n "$publisher" --function-name PublishOrders --query default -o tsv)
run_id="lt$(date +%s)"
per_call=$(( (count + parallel - 1) / parallel ))

backlog() {
  # A dict prints as one tab-separated line in tsv; a list prints one value per line and read would miss the second.
  az servicebus topic subscription show -g "$shared_rg" --namespace-name "$namespace" \
    --topic-name orders -n orders-subscriber \
    --query "{active: countDetails.activeMessageCount, dead: countDetails.deadLetterMessageCount}" -o tsv
}

echo "run $run_id: $count orders, $parallel parallel calls of $per_call -> $publisher"
start=$(now)
responses=$(mktemp -d)
for i in $(seq 1 "$parallel"); do
  # 200 = all sent, 503 = Service Bus throttled the call part way ({"sent": n, "error": ...}).
  curl -sS -X POST "https://$host/api/orders?count=$per_call&runId=$run_id" -H "x-functions-key: $key" \
    -o "$responses/$i.json" -w "%{http_code}\n" > "$responses/$i.status" &
done
wait
sent_at=$(now)
# One jq per file: response bodies have no trailing newline, so concatenating them breaks parsing.
sent=0
for f in "$responses"/*.json; do
  n=$(jq -r 'if type == "object" then .sent // 0 else 0 end' "$f" 2>/dev/null || echo 0)
  sent=$((sent + ${n:-0}))
done
failed=$(cat "$responses"/*.status | awk '$1 != 200' | wc -l | tr -d ' ')
printf 'sent %s of %s in %.1f s (%s calls not 200)\n' "$sent" "$count" "$(echo "$sent_at - $start" | bc)" "$failed"
for f in "$responses"/*.json; do
  jq -c 'select(type == "object" and .error != null)' "$f" 2>/dev/null || true
done

while true; do
  read -r active dead < <(backlog)
  printf '  backlog %s, dead-lettered %s\n' "$active" "$dead"
  [ "$active" -eq 0 ] && break
  sleep 5
done
done_at=$(now)
total=$(echo "$done_at - $start" | bc)
printf 'drained in %.1f s total, %.0f msg/s end to end\n' "$total" "$(echo "$sent / $total" | bc -l)"

app_id=$(az monitor app-insights component show -g "$subscriber_rg" --query "[0].appId" -o tsv)
echo "App Insights (ingestion can lag 1-3 min; re-run the query below if counts are low):"
query="traces
| extend run = tostring(coalesce(customDimensions['RunId'], customDimensions['prop__RunId']))
| where run == '$run_id'
| extend latency = todouble(coalesce(customDimensions['LatencyMs'], customDimensions['prop__LatencyMs']))
| summarize processed = count(), p50_ms = percentile(latency, 50), p95_ms = percentile(latency, 95),
            p99_ms = percentile(latency, 99), max_ms = max(latency), first_at = min(timestamp), last_at = max(timestamp)"
sleep 90
az monitor app-insights query --app "$app_id" --analytics-query "$query" \
  --query "tables[0].{columns: columns[].name, rows: rows}" -o json
