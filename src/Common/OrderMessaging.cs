namespace Samples.Common;

/// <summary>Service Bus names and message properties shared by publisher and subscriber.</summary>
public static class OrderMessaging
{
    /// <summary>Topic the publisher sends orders to (created by the integration_landing_zone example).</summary>
    public const string OrdersTopic = "orders";

    /// <summary>Subscription the subscriber function reads from.</summary>
    public const string OrdersSubscription = "orders-subscriber";

    /// <summary>App setting prefix of the identity-based Service Bus connection.</summary>
    public const string ConnectionName = "ServiceBusConnection";

    /// <summary>Message property the subscription's SQL filter matches on.</summary>
    public const string SourceProperty = "source";

    /// <summary>The only <see cref="SourceProperty"/> value the subscription accepts.</summary>
    public const string WebshopSource = "webshop";

    /// <summary>Message property that groups the orders of one load test run.</summary>
    public const string RunIdProperty = "runId";

    /// <summary>Message subject for a new order.</summary>
    public const string OrderCreatedSubject = "order-created";
}
