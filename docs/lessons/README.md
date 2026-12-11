# Lessons from live deployments

Rules we follow because a real deployment or load test proved them. Each rule says what to do, why, and
where the repository applies it.

## Identity and pipelines

| Rule | Why | Where |
| --- | --- | --- |
| Register the GitHub OIDC subject in the immutable format `repo:<owner>@<owner-id>/<repo>@<repo-id>:environment:<env>` for repositories created, renamed or transferred after 15 July 2026. | Entra ID compares the subject exactly; the old `repo:<owner>/<repo>` form fails with `AADSTS700213`, and the error prints the subject to register. | [setup guide](../setup/README.md), [pipelines](../../pipelines/README.md) |
| Keep tenant, subscription and client IDs in GitHub **secrets**, not variables. | Variables are printed in plain text in public run logs, including `terraform apply` output; secrets are masked. The workflow reads `secrets.X \|\| vars.X`. | `.github/workflows/terraform-deploy.yml` |
| Plan in an environment without reviewers, apply the saved plan in one with required reviewers. | The approval covers exactly the plan that was reviewed; nothing is re-planned after approval. | `terraform-deploy.yml`, Azure DevOps stage templates |
| Give the deployment identity *Role Based Access Control Administrator* with a condition that lists only the data-plane roles the modules assign. | The modules create least-privilege role assignments; full Owner or User Access Administrator is not needed. | [setup guide](../setup/README.md) |
| In Azure DevOps, download each pipeline artifact by name (`- download: current` with `artifact: app-Publisher`). | `patterns` are matched inside each artifact, so `app-*/*.zip` over all artifacts downloaded nothing and the app deploy found no package. | `pipelines/azure-devops/examples/integration-platform/application.yml` |
| Keep secret values for one environment in one place (GitHub secret or Azure DevOps variable group), or expect a plan diff when you switch pipelines. | The first Azure DevOps plan after GitHub deploys showed 1 change: the Key Vault secret value from the variable group differed from the GitHub one. | [pipelines](../../pipelines/README.md) |
| On a free Azure DevOps organization, plan for agent queue time. | One hosted parallel job is shared by every project in the organization; the plan stage waited over an hour for an agent. | [pipelines](../../pipelines/README.md) |

## Function apps

| Rule | Why | Where |
| --- | --- | --- |
| Deploy pre-built .NET isolated apps with `az functionapp deployment source config-zip --build-remote false`, and set `SCM_DO_BUILD_DURING_DEPLOYMENT=false` and `ENABLE_ORYX_BUILD=false`. | OneDeploy (`az functionapp deploy`) still ran an Oryx build on the `dotnet publish` output and returned HTTP 400. | `terraform-deploy.yml`, `function_app_stack` |
| Warm up a Basic or Consumption app after a deploy before measuring anything. | With `alwaysOn` off, the first call after a restart took more than 60 s, which looks like a timeout in tools such as `az functionapp function keys list`. | `tools/loadtest/servicebus-load.sh` |
| Set `WEBSITE_RUN_FROM_PACKAGE=1`, `WEBSITES_ENABLE_APP_SERVICE_STORAGE=true` and `WEBSITE_ENABLE_SYNC_UPDATE_SITE=true` in Terraform, plus `WEBSITES_CONTAINER_START_TIME_LIMIT=600`. | The `AzureFunctionApp` task adds the first three before a zip deploy, and Terraform removed them again on every apply. Each change restarts the app mid deploy; Kudu then lost the package (400, or a 19-minute hang). | `function_app_stack` |
| Give two .NET function apps on one plan at least B2 outside production. | On B1 (one vCPU) the plan sat at 97-99% CPU during deploys, container start grew from 61 s to 227 s and then passed the 230 s startup probe limit. | example `non_production_plan_sku` |
| Use `ManagedIdentityCredential` in Azure and `DefaultAzureCredential` only in development. | One deterministic credential, no chain of attempts at cold start. | `src/Common/HostingExtensions.cs` |
| Expect a few storage 403 errors (`AuthorizationPermissionMismatch`) from a new app whose host reaches its storage with the managed identity, and do not react to them. | The roles can only be assigned once the app and its identity exist, and Azure applies them within minutes: in the live test the new subscriber logged 4 such errors in its first 5 minutes, then none, and drained every message. | `function_app_stack` (`storage_uses_managed_identity`) |
| Send isolated worker logs to Application Insights explicitly and turn off adaptive sampling when you query per-message data. | Without `ConfigureFunctionsApplicationInsights()` only host telemetry arrives; with sampling on, a 10,000-message run kept 760 of 1,420 trace rows. | `src/Common/HostingExtensions.cs` |

## Service Bus

| Rule | Why | Where |
| --- | --- | --- |
| Assign *Azure Service Bus Data Sender* on the topic's resource ID, and test that the role exists. | A role scoped to a topic name instead of its ID never existed in Azure; mocked plan tests passed, the live publisher got HTTP 500. | `function_app_stack`, `tests/plan.tftest.hcl` |
| Catch `ServiceBusException` after the SDK's retries and return 503 with how many messages were accepted. | Throttling (`ServiceBusy`) otherwise surfaces as an unhandled 500, and the caller cannot tell how much was sent. | `src/Publisher/PublishOrders.cs` |
| Make MessageId unique per sender call, not per run. | Parallel senders sharing a run id produced duplicate MessageIds; with duplicate detection on, those messages would be dropped without an error. | `src/Publisher/PublishOrders.cs` |
| Settle messages explicitly: dead-letter a body that can never be processed, throw on transient failures. | Retrying a malformed message until max delivery count only delays the dead-letter queue. | `src/Subscriber/ProcessOrder.cs` |
| Size the consumer, not the namespace, for throughput. | 10,000 orders were accepted in 30 s; one Basic-plan subscriber drained them at about 26 messages per second (p95 end-to-end latency 333 s, all of it queue wait). | [load test](../../tools/loadtest/servicebus-load.sh) |
| Pay for explicit settlement with consumer concurrency, not by going back to auto-complete. | `CompleteMessageAsync` adds one round trip per message: with one Basic instance the drain of 10,000 orders went from 26 to 22 messages per second (p95 333 s to 398 s). | `src/Subscriber/ProcessOrder.cs`, `host.json` |
| Make a load script verify every call: HTTP status, the `sent` count, unique MessageIds and the dead-letter count. | The first 10,000-order run reported success while 3 of 10 calls had failed and 3,000 orders were never sent. | `tools/loadtest/servicebus-load.sh` |

## Networking

| Rule | Why | Where |
| --- | --- | --- |
| Create storage tables through Azure Resource Manager (`azapi_resource` on `tableServices/tables`) when the storage firewall admits only the app subnet. | With `network_mode = service_endpoints` a GitHub-hosted runner got `403 Forbidden` from `azurerm_storage_table` on two runs in a row; the same table through `azapi_resource` applied on the first try, without opening the firewall. | `function_app_stack` |
| Set `features { storage { data_plane_available = false } }` in every root module that locks storage to a network. | Refreshing a storage account otherwise calls its data plane, which the firewall rejects for a deployer outside the network. | `terraform/examples/integration_platform/versions.tf` |
| Pass per-run switches such as `network_mode` as a JSON input (`tf_vars`), and write JSON secrets from a file or stdin, not as a PowerShell argument. | Windows PowerShell 5.1 strips the quotes from a JSON argument to a native command, so `TF_VARS_JSON` arrived invalid and the first plan failed. | `terraform-deploy.yml`, [setup guide](../setup/README.md) |
| Turn on Always On for function apps with Service Bus triggers on a dedicated (Basic or Standard) plan. | In the live test the subscriber on B1 with Always On off went idle and did not wake for new messages: 100 orders waited about 2 minutes until an HTTP call woke the host, then drained in seconds (p95 about 400 s instead of seconds). | `function_app_stack` turns `always_on` on by default for Dedicated plans |
| Choose the Service Bus SKU for the network mode the environment will end up in, before it holds messages. | Switching `network_mode` from `public` to `private_endpoints` moves Service Bus from Standard to Premium, which replaces the namespace with its topics and subscriptions: in the live test the subscriber logged 64 receive errors until the new entities and roles existed, and messages in flight would be lost. | example `network_mode` |
| Deny public traffic with access restrictions (`ip_restriction_default_action = "Deny"`) when a Function App has a private endpoint, and give the SCM site its own rules. | A private endpoint does not close the public one; access restrictions do not apply to private endpoint traffic. In the live test both apps and their SCM sites answered 403 from the internet, still loaded their functions through the private endpoints, and the pipeline deployed the code by allowing its agent on the SCM sites for the deploy only. | `function_app_stack`, example `private_endpoints`, `deployer-firewall.sh open-scm` |
| Put the pipeline agent inside the network before you lock down a data plane that Terraform writes to. | Terraform writes Key Vault secrets through the Key Vault data plane; a hosted runner can't reach a vault that only accepts a private endpoint. | [networking guide](../networking.md) |

## Role assignments

| Rule | Why | Where |
| --- | --- | --- |
| Give the pipeline identity *Role Based Access Control Administrator* with the condition *Constrain roles and principal types* for adding **and** removing assignments, never Owner or User Access Administrator. | Owner or User Access Administrator can grant any role, including to itself. With the condition the identity could only give the 8 catalogue roles to groups and service principals; the full example deployed with it. | [docs/security](../security/role-assignments.md), `scripts/setup/delegate-role-assignments.sh` |
| Keep the assignable roles in one catalogue that both the modules (plan-time precondition) and the condition are built from. | Two lists drift: a role missing from the condition fails only at apply time, in the middle of a deployment. | `terraform/modules/basic/role_catalogue/roles.json` |
| Exclude the pipeline identity itself from its own role assignment condition (`PrincipalId ForAnyOfAllValues:GuidNotEquals {self}`), allowing only the roles it must give itself. | A condition on roles and principal types alone let the identity give itself any catalogue role, for example *Storage Blob Data Owner* on the state account: a path from a pipeline run to every environment's state and secrets. | `scripts/setup/delegate-role-assignments.sh`, [docs/security](../security/role-assignments.md) |
| Leave resource locks to the subscription owner, not to the pipeline. | Creating a lock needs `Microsoft.Authorization/locks/*`; *Contributor* excludes it and *RBAC Administrator* does not grant it, so a module that locked `acc`/`prd` resource groups would fail the first apply there. A *CanNotDelete* lock also blocks deleting role assignments and replacing resources. | `scripts/setup/lock-resource-groups.sh`, `workload_base` (`lock_production = false`) |
| Prove the condition from the identity itself, and remove a test assignment by its ID. | With `principalType` set, Azure creates an assignment for an object ID that does not exist (no directory lookup), and `az role assignment delete --assignee` then fails because it looks the ID up in Microsoft Graph. | `pipelines/azure-devops/rbac-condition-check.yml` |
| Tear an environment down with `terraform destroy`, not by deleting its resource groups. | Diagnostic settings outlive their resource and a recovered soft-deleted Key Vault keeps its secrets: the next apply failed with *already exists* on three diagnostic settings and one secret. | [setup guide](../setup/README.md#clean-up) |
| Sign in with MFA (`az login`) before a local `terraform destroy` or any other change with a user account. | Azure refuses create, update and delete calls from user accounts without MFA (*RequestDisallowedByAzure*); in the live test an `az login` without MFA could read everything but not delete an orphaned diagnostic setting. Pipeline identities are not affected. | [setup guide](../setup/README.md#clean-up) |

## Terraform

| Rule | Why | Where |
| --- | --- | --- |
| Keep every `count` and `for_each` known at plan: bool flags, object inputs, static map keys, no `depends_on` on modules. | azurerm fails with *Invalid count argument* when a key or count depends on an ID created in the same apply. | `skills/azure-terraform-module/SKILL.md` |
| Run a full mocked `terraform plan` of the example in CI. | It proves the layers wire together without an Azure login. It does not prove role scopes or app behaviour: that takes a live smoke test. | `terraform/examples/integration_platform/tests` |
| Destroy from the pipeline identity, or give the person running `terraform destroy` a Key Vault data-plane role first. | With RBAC Key Vaults only the pipeline identity can read secrets; a destroy run by a subscription Owner failed in refresh with 403 on the secret. | [setup guide](../setup/README.md) |
