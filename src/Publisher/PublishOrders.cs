using System.Diagnostics;
using System.Globalization;
using System.Text.Json;
using Azure.Messaging.ServiceBus;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.Logging;
using Samples.Common;

namespace Samples.Publisher;

/// <summary>HTTP endpoint that sends sample orders to the "orders" topic, used by the load test.</summary>
public sealed partial class PublishOrders(ServiceBusSender sender, ILogger<PublishOrders> logger)
{
    internal const int MaxCount = 100_000;
    private const int RunIdLength = 8;
    private const int CallIdLength = 6;
    private const string SampleCustomer = "sample-customer";
    private const int MinAmount = 10;
    private const int AmountSpread = 90;

    /// <summary>
    /// POST /api/orders?count=1000[&amp;runId=...] sends <c>count</c> orders in batches.
    /// Returns 200 with the number sent, or 503 with the number Service Bus accepted before it failed
    /// (throttling or timeouts that outlasted the client's own retries).
    /// </summary>
    [Function("PublishOrders")]
    public async Task<IActionResult> RunAsync(
        [HttpTrigger(AuthorizationLevel.Function, "post", Route = "orders")] HttpRequest request,
        CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(request);

        var count = ParseCount(request.Query["count"].ToString());
        if (count is < 1 or > MaxCount)
        {
            return new BadRequestObjectResult(
                string.Create(CultureInfo.InvariantCulture, $"count must be a number between 1 and {MaxCount}."));
        }

        var runId = request.Query["runId"].FirstOrDefault() ?? NewId(RunIdLength);

        // Parallel calls of one load test share the runId; the callId keeps MessageId and OrderId unique.
        var callId = NewId(CallIdLength);
        var stopwatch = Stopwatch.StartNew();
        var sent = 0;

        try
        {
            while (sent < count)
            {
                using var batch = await sender.CreateMessageBatchAsync(cancellationToken);
                var next = sent;
                while (next < count && batch.TryAddMessage(CreateMessage(runId, callId, next)))
                {
                    next++;
                }

                await sender.SendMessagesAsync(batch, cancellationToken);
                sent = next;
            }
        }
        catch (ServiceBusException exception)
        {
            LogSendFailed(exception, runId, callId, sent, exception.Reason);
            return new ObjectResult(new { runId, callId, sent, error = Enum.GetName(exception.Reason) })
            {
                StatusCode = StatusCodes.Status503ServiceUnavailable,
            };
        }

        LogSent(runId, callId, sent, stopwatch.ElapsedMilliseconds);
        return new OkObjectResult(new { runId, callId, sent, elapsedMs = stopwatch.ElapsedMilliseconds });
    }

    // No count means one order; anything that is not a plain positive number fails the range check.
    private static int ParseCount(string value)
    {
        if (string.IsNullOrEmpty(value))
        {
            return 1;
        }

        return int.TryParse(value, NumberStyles.None, CultureInfo.InvariantCulture, out var parsed) ? parsed : 0;
    }

    private static string NewId(int length) =>
        Guid.NewGuid().ToString("N", CultureInfo.InvariantCulture)[..length];

    private static ServiceBusMessage CreateMessage(string runId, string callId, int index)
    {
        var orderId = string.Create(CultureInfo.InvariantCulture, $"{runId}-{callId}-{index:D6}");
        var order = new Order(orderId, SampleCustomer, MinAmount + (index % AmountSpread), DateTimeOffset.UtcNow);
        var message = new ServiceBusMessage(JsonSerializer.SerializeToUtf8Bytes(order))
        {
            ContentType = "application/json",
            MessageId = order.OrderId,
            Subject = OrderMessaging.OrderCreatedSubject,
        };
        message.ApplicationProperties[OrderMessaging.SourceProperty] = OrderMessaging.WebshopSource;
        message.ApplicationProperties[OrderMessaging.RunIdProperty] = runId;
        return message;
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Run {RunId}/{CallId}: sent {Count} orders in {ElapsedMs} ms")]
    private partial void LogSent(string runId, string callId, int count, long elapsedMs);

    [LoggerMessage(Level = LogLevel.Error, Message = "Run {RunId}/{CallId}: sending failed after {Count} orders ({Reason})")]
    private partial void LogSendFailed(Exception exception, string runId, string callId, int count, ServiceBusFailureReason reason);
}
