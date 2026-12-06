using Azure.Core;
using Azure.Identity;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Samples.Common;

/// <summary>Host setup both function apps use.</summary>
public static class HostingExtensions
{
    private const string ApplicationInsightsLoggerProvider =
        "Microsoft.Extensions.Logging.ApplicationInsights.ApplicationInsightsLoggerProvider";

    /// <summary>
    /// The credential for Service Bus and Storage. In Azure it is the app's system-assigned managed identity
    /// (set by the function_app_stack module): one deterministic credential, no chain of attempts at cold start.
    /// Locally it falls back to <see cref="DefaultAzureCredential"/> (Azure CLI, Visual Studio and so on).
    /// </summary>
    public static TokenCredential CreateAzureCredential(this IHostEnvironment environment)
    {
        ArgumentNullException.ThrowIfNull(environment);
        return environment.IsDevelopment()
            ? new DefaultAzureCredential()
            : new ManagedIdentityCredential(ManagedIdentityId.SystemAssigned);
    }

    /// <summary>
    /// Sends the worker's own ILogger output to Application Insights, not only the host's, and keeps
    /// Information level (the provider's default rule drops everything below Warning).
    /// Adaptive sampling is off: the load test reads per-message latency from these traces, and a 10,000-message
    /// run kept only 760 of 1,420 rows with it on. host.json turns it off for the host the same way.
    /// </summary>
    public static IServiceCollection AddWorkerApplicationInsights(this IServiceCollection services)
    {
        services
            .AddApplicationInsightsTelemetryWorkerService(options => options.EnableAdaptiveSampling = false)
            .ConfigureFunctionsApplicationInsights();

        services.Configure<LoggerFilterOptions>(options =>
        {
            var defaultRule = options.Rules.FirstOrDefault(rule =>
                string.Equals(rule.ProviderName, ApplicationInsightsLoggerProvider, StringComparison.Ordinal));
            if (defaultRule is not null)
            {
                options.Rules.Remove(defaultRule);
            }
        });

        return services;
    }

    /// <summary>Reads a required setting or stops the host at startup with the app setting name to fix.</summary>
    public static string GetRequiredSetting(this IConfiguration configuration, string key)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        ArgumentException.ThrowIfNullOrWhiteSpace(key);
        var value = configuration[key];
        return string.IsNullOrWhiteSpace(value)
            ? throw new InvalidOperationException($"App setting {key.Replace(":", "__", StringComparison.Ordinal)} is not set.")
            : value;
    }
}
