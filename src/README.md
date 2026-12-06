# Sample function apps

Two .NET 10 isolated worker apps deployed on top of `terraform/examples/integration_platform`:

| Project | What it does |
| --- | --- |
| `Publisher` | `POST /api/orders?count=N` sends N orders to the `orders` topic in batches. Returns 503 with the number sent when Service Bus throttles. |
| `Subscriber` | Reads `orders/orders-subscriber`, writes each order to the `processedorders` table, dead-letters messages that are not orders. |
| `Common` | The `Order` contract, Service Bus names and host setup (managed identity credential, worker logs to Application Insights). |
| `Publisher.Tests` | xUnit v3 tests for the publisher with an in-memory `ServiceBusSender`. |

## Build and test

```bash
cd src
dotnet build Samples.slnx
dotnet test --solution Samples.slnx
```

## Code quality is enforced by the build

- `Directory.Build.props`: nullable on, `AnalysisMode=All`, SonarAnalyzer, Meziantou and Roslynator analyzers, every warning is an error.
- `Directory.Packages.props`: Central Package Management, all versions in one place.
- `.editorconfig`: style and naming as errors. The few rules switched off each have a reason next to them.
- `global.json`: `dotnet test` uses Microsoft.Testing.Platform (xunit.v3).

Credentials: in Azure the apps use their system-assigned managed identity (`ManagedIdentityCredential`), locally (`AZURE_FUNCTIONS_ENVIRONMENT=Development`) `DefaultAzureCredential`. No connection strings or keys.
