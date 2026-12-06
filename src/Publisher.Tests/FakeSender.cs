using Azure.Messaging.ServiceBus;

namespace Samples.Publisher.Tests;

/// <summary>
/// In-memory <see cref="ServiceBusSender"/>: batches hold up to <c>batchCapacity</c> messages, and the
/// send number <c>failOnSend</c> (1-based) throws <see cref="ServiceBusFailureReason.ServiceBusy"/>.
/// </summary>
internal sealed class FakeSender(int batchCapacity, int failOnSend = 0) : ServiceBusSender
{
    private readonly Dictionary<ServiceBusMessageBatch, List<ServiceBusMessage>> _batches = [];
    private int _sends;

    public List<ServiceBusMessage> Sent { get; } = [];

    public override ValueTask<ServiceBusMessageBatch> CreateMessageBatchAsync(CancellationToken cancellationToken = default)
    {
        var store = new List<ServiceBusMessage>();
        var batch = ServiceBusModelFactory.ServiceBusMessageBatch(
            batchSizeBytes: 0,
            batchMessageStore: store,
            tryAddCallback: _ => store.Count < batchCapacity);
        _batches[batch] = store;
        return ValueTask.FromResult(batch);
    }

    public override Task SendMessagesAsync(ServiceBusMessageBatch messageBatch, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(messageBatch);
        _sends++;
        if (_sends == failOnSend)
        {
            throw new ServiceBusException("Namespace is throttled.", ServiceBusFailureReason.ServiceBusy);
        }

        Sent.AddRange(_batches[messageBatch]);
        return Task.CompletedTask;
    }

    // Nothing to close: the base implementation (also used by DisposeAsync) would close an AMQP link
    // this fake never opened.
    public override Task CloseAsync(CancellationToken cancellationToken = default) => Task.CompletedTask;
}
