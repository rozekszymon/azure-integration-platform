# Service Bus load test

Sends sample orders through the integration platform example and measures how fast the subscriber
drains them:

![Integration platform and load test](../../docs/diagrams/integration-platform.png)

Source: [integration-platform.drawio](../../docs/diagrams/integration-platform.drawio).

```bash
terraform -chdir=terraform/examples/integration_platform output -json > outputs.json
tools/loadtest/servicebus-load.sh outputs.json 10000 10
```

It prints the send time, the backlog every 5 seconds until it is empty, dead-lettered messages, the
end-to-end throughput and, from Application Insights, p50/p95/p99 latency between enqueue and
processing. Every run has its own `runId`, which is also the table's PartitionKey.

The function code is in [`src/Publisher`](../../src/Publisher) and [`src/Subscriber`](../../src/Subscriber)
(.NET 10 isolated worker, managed identity for Service Bus and Table Storage, no connection strings).
Subscriber concurrency is set in `src/Subscriber/host.json` (`maxConcurrentCalls`, `prefetchCount`).
