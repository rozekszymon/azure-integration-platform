using Azure.Data.Tables;
using Microsoft.Azure.Functions.Worker.Builder;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Samples.Common;
using Samples.Subscriber;

var builder = FunctionsApplication.CreateBuilder(args);

// Set by the function_app_stack module when storage_tables is not empty.
var tableServiceUri = new Uri(builder.Configuration.GetRequiredSetting("TableStorage:ServiceUri"));
var credential = builder.Environment.CreateAzureCredential();

builder.Services.AddSingleton(_ => new TableClient(tableServiceUri, ProcessOrder.TableName, credential));
builder.Services.AddWorkerApplicationInsights();

await builder.Build().RunAsync();
