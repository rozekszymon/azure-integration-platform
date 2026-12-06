using System.Text.Json;
using Azure.Data.Tables;
using Azure.Messaging.ServiceBus;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.Logging;
using Samples.Common;

namespace Samples.Subscriber;

/// <summary>
/// Receives orders from orders/orders-subscriber with the app's managed identity (Azure Service Bus Data
/// Receiver on that subscription only) and records each one in a storage table.
/// </summary>
public sealed partial class ProcessOrder(TableClient table, ILogger<ProcessOrder> logger)
{
    /// <summary>Table the processed orders go to (created by the function_app_stack module).</summary>
    public const string TableName = "processedorders";

    private const string NoRunId = "none";
    private const string InvalidOrderReason = "InvalidOrder";

    /// <summary>
    /// Settlement is explicit: a message that is not a valid order goes to the dead-letter queue at once
    /// (retrying cannot fix it), a failure while saving is thrown so Service Bus redelivers the message.
    /// </summary>
    [Function("ProcessOrder")]
    public async Task RunAsync(
        [ServiceBusTrigger(OrderMessaging.OrdersTopic, OrderMessaging.OrdersSubscription, Connection = OrderMessaging.ConnectionName, AutoCompleteMessages = false)]
        ServiceBusReceivedMessage message,
        ServiceBusMessageActions messageActions,
        CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(message);
        ArgumentNullException.ThrowIfNull(messageActions);

        var order = TryReadOrder(message);
        if (order is null)
        {
            LogInvalidOrder(message.MessageId);
            await messageActions.DeadLetterMessageAsync(
                message,
                deadLetterReason: InvalidOrderReason,
                deadLetterErrorDescription: "Body is not an order JSON document.",
                cancellationToken: cancellationToken);
            return;
        }

        var runId = message.ApplicationProperties.TryGetValue(OrderMessaging.RunIdProperty, out var value) && value is string id
            ? id
            : NoRunId;
        var processedAt = DateTimeOffset.UtcNow;
        var latency = processedAt - message.EnqueuedTime;

        // PartitionKey = load test run, RowKey = order id: redeliveries overwrite instead of duplicating.
        await table.UpsertEntityAsync(
            new TableEntity(runId, order.OrderId)
            {
                ["Amount"] = (double)order.Amount,
                ["EnqueuedAt"] = message.EnqueuedTime,
                ["ProcessedAt"] = processedAt,
                ["LatencyMs"] = latency.TotalMilliseconds,
                ["DeliveryCount"] = message.DeliveryCount,
            },
            TableUpdateMode.Replace,
            cancellationToken);

        await messageActions.CompleteMessageAsync(message, cancellationToken);
        LogProcessed(order.OrderId, runId, (long)latency.TotalMilliseconds);
    }

    private static Order? TryReadOrder(ServiceBusReceivedMessage message)
    {
        try
        {
            var order = JsonSerializer.Deserialize<Order>(message.Body.ToMemory().Span);
            return order is { OrderId.Length: > 0 } ? order : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Processed {OrderId} from run {RunId} in {LatencyMs} ms")]
    private partial void LogProcessed(string orderId, string runId, long latencyMs);

    [LoggerMessage(Level = LogLevel.Warning, Message = "Message {MessageId} is not a valid order, dead-lettered")]
    private partial void LogInvalidOrder(string messageId);
}
