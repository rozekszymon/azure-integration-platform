using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Logging.Abstractions;
using Samples.Common;
using Xunit;

namespace Samples.Publisher.Tests;

public sealed class PublishOrdersTests
{
    [Theory]
    [InlineData("0")]
    [InlineData("-5")]
    [InlineData("abc")]
    [InlineData("100001")]
    public async Task RunAsync_CountOutOfRange_ReturnsBadRequest(string count)
    {
        await using var sender = new FakeSender(batchCapacity: 10);

        var result = await CreateFunction(sender).RunAsync(Request($"?count={count}"), TestContext.Current.CancellationToken);

        Assert.IsType<BadRequestObjectResult>(result);
        Assert.Empty(sender.Sent);
    }

    [Fact]
    public async Task RunAsync_AllBatchesAccepted_ReturnsOkAndSendsEveryOrder()
    {
        await using var sender = new FakeSender(batchCapacity: 3);

        var result = await CreateFunction(sender).RunAsync(Request("?count=7&runId=run1"), TestContext.Current.CancellationToken);

        var ok = Assert.IsType<OkObjectResult>(result);
        Assert.Equal(7, SentCount(ok));
        Assert.Equal(7, sender.Sent.Count);
        Assert.All(sender.Sent, message =>
        {
            Assert.Equal(OrderMessaging.WebshopSource, message.ApplicationProperties[OrderMessaging.SourceProperty]);
            Assert.Equal("run1", message.ApplicationProperties[OrderMessaging.RunIdProperty]);
        });
    }

    [Fact]
    public async Task RunAsync_ServiceBusThrottles_Returns503WithOrdersAcceptedSoFar()
    {
        // Batches of 2, the second send is throttled: only the first batch counts as sent.
        await using var sender = new FakeSender(batchCapacity: 2, failOnSend: 2);

        var result = await CreateFunction(sender).RunAsync(Request("?count=6"), TestContext.Current.CancellationToken);

        var failed = Assert.IsType<ObjectResult>(result);
        Assert.Equal(StatusCodes.Status503ServiceUnavailable, failed.StatusCode);
        Assert.Equal(2, SentCount(failed));
        Assert.Equal(2, sender.Sent.Count);
    }

    [Fact]
    public async Task RunAsync_ParallelCallsWithSameRunId_UseDistinctMessageIds()
    {
        await using var sender = new FakeSender(batchCapacity: 100);
        var function = CreateFunction(sender);

        await function.RunAsync(Request("?count=50&runId=shared"), TestContext.Current.CancellationToken);
        await function.RunAsync(Request("?count=50&runId=shared"), TestContext.Current.CancellationToken);

        Assert.Equal(100, sender.Sent.Select(message => message.MessageId).Distinct(StringComparer.Ordinal).Count());
    }

    private static PublishOrders CreateFunction(FakeSender sender) =>
        new(sender, NullLogger<PublishOrders>.Instance);

    private static HttpRequest Request(string queryString)
    {
        var context = new DefaultHttpContext();
        context.Request.Method = HttpMethods.Post;
        context.Request.QueryString = new QueryString(queryString);
        return context.Request;
    }

    private static int SentCount(ObjectResult result) =>
        (int)result.Value!.GetType().GetProperty("sent")!.GetValue(result.Value)!;
}
