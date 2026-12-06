using Azure.Messaging.ServiceBus;
using Microsoft.Azure.Functions.Worker.Builder;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Samples.Common;

var builder = FunctionsApplication.CreateBuilder(args);
builder.ConfigureFunctionsWebApplication();

// Same identity-based setting the Service Bus trigger uses (set by the function_app_stack module).
var fullyQualifiedNamespace = builder.Configuration.GetRequiredSetting("ServiceBusConnection:fullyQualifiedNamespace");
var credential = builder.Environment.CreateAzureCredential();

// One client and one sender for the app's lifetime: both hold the AMQP connection and are thread safe.
builder.Services.AddSingleton(_ => new ServiceBusClient(fullyQualifiedNamespace, credential));
builder.Services.AddSingleton(sp => sp.GetRequiredService<ServiceBusClient>().CreateSender(OrderMessaging.OrdersTopic));
builder.Services.AddWorkerApplicationInsights();

await builder.Build().RunAsync();
