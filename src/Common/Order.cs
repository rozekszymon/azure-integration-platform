namespace Samples.Common;

/// <summary>The order message the publisher sends to the "orders" topic and the subscriber reads.</summary>
public sealed record Order(string OrderId, string Customer, decimal Amount, DateTimeOffset CreatedAt);
