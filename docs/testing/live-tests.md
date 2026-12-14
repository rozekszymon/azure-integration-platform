# Live tests on Azure

Everything in this repository that deploys is tested on a real Azure subscription before it is merged, through the
same pipelines you would use: GitHub Actions and Azure DevOps (workload identity federation, plan, approval, apply).
Mocked `terraform test` runs in CI on every pull request; this page lists what was proven live on top of that.
What each test taught us is written as rules in [docs/lessons](../lessons/README.md).

| Date | Pipeline | What was deployed | Verified |
| --- | --- | --- | --- |
| 2026-12-14 | Azure DevOps | Security first, step 2 and 3: resource group vending from `main`, example deployed into the vended groups with `SeparatePlanIdentity`; API Management Developer with the `orders` API | Vending created 4 groups with tags and gave deploy Contributor, plan the custom Terraform Plan Reader and the developer group Contributor, on each group only; it ran again on its own after the merge. The deploy identity had no role on the subscription: plan, approval, apply (37 resources, no resource group) and app deploy passed, 120 orders, 0 dead letters. `rbac-condition-check` on a vended group: 7/7. With plain Reader the second plan failed with 403 on `Microsoft.Web/sites/config/list/action` (Function App settings), with Terraform Plan Reader all 37 resources refreshed, no changes. API: no token, wrong audience or a garbage token got 401; a token with only `Orders.Read` got GET 200 and POST 403; the API's service principal requires an app role assignment. Gateway logs did not reach Log Analytics (fixed afterwards, not retested). Screenshots: [security evidence](security-evidence.md). |
| 2026-12-14 | Azure DevOps | Security first: example from a feature branch with `CreateResourceGroups`, `public` | The role condition rebuilt from the 11-role catalogue, check passed. Plan, approval, apply and app deploy passed after the boolean `TfVars` fix (two earlier runs stopped at plan with `TF_VAR_create_resource_groups=True`). 100 of 100 orders processed, 0 dead letters, p50 918 ms, p95 1,570 ms. Service Bus `disableLocalAuth`: a send with the SAS key got HTTP 401 and the diagnostic log says SAS is disabled. Both storage accounts refuse Shared Key (`KeyBasedAuthenticationNotPermitted`). Both Key Vaults RBAC, default action Deny (purge protection off in `dev` by design). Publisher only Data Sender on its topic, subscriber only Data Receiver on its subscription. |
| 2026-12-11 | Azure DevOps | Condition with self-exclusion; owner lock script; example on `main` | `rbac-condition-check` 7/7: the identity could not give itself Reader, User Access Administrator, Storage Blob Data Owner or Key Vault Secrets User, nor a catalogue role to a user; it could give itself Key Vault Secrets Officer (`self_assignable`) and a catalogue role to a service principal, both removed again. `lock-resource-groups` locked a test group, its delete was refused with `ScopeLocked`, then unlocked and deleted. The full example (51 resources) applied with the new condition, 100 of 100 orders delivered, 0 dead letters. |
| 2026-12-10 | Azure DevOps | Example, `network_mode` `public` then `private_endpoints`, from a feature branch | The plan is stored next to the state and deleted after apply, also after a failed apply; nothing but the readable plan is a pipeline artifact. Both Function App hosts run on managed identity storage with Shared Key off. 200 orders published and drained, no dead letters. In `private_endpoints` both apps and their SCM sites answer 403 from the internet, the code deploy went through a temporary SCM rule for the agent, no IP rules were left behind. `terraform destroy` removed all 87 resources. |
| 2026-12-09 | Azure DevOps | Pipeline identity with *RBAC Administrator* and the *Constrain roles and principal types* condition | The identity could not give itself Reader or User Access Administrator, nor a catalogue role to a user; it could add and remove a catalogue role for a service principal. The full example deployed with the condition in place. |
| 2026-12-08 | GitHub Actions, Azure DevOps | Example in `public`, `service_endpoints` and `private_endpoints` | Service Bus, Key Vault and storage locked to the app subnet or to private endpoints with private DNS; the agent IP opened on the data-plane firewalls only around apply and removed afterwards (0 rules left on three resources). Always On keeps Service Bus triggers alive on Dedicated plans. |
| 2026-12-07 | Azure DevOps | Example and both sample apps | First end-to-end run of the stage templates: plan, approval, apply, app deploy by artifact name. |
| 2026-12-06 | GitHub Actions | Example and both sample apps, `public` | 10,000 orders accepted in 30 s and drained by one Basic-plan subscriber at about 26 messages per second, every call, `sent` count, MessageId and dead letter verified ([load test](../../tools/loadtest/README.md)). |

## How a live test runs

1. The change goes to a branch; CI runs `fmt`, `validate`, the role catalogue check and the mocked `terraform test`.
2. The Azure DevOps example pipeline (`pipelines/azure-devops/deploy-example.yml`) plans the branch into the `dev`
   environment, a person approves, the pipeline applies the saved plan and deploys the sample apps.
3. The deployed environment is checked from the outside: app settings, role assignments, firewalls and access
   restrictions, function hosts, a message flow through Service Bus, logs in Application Insights.
4. `terraform destroy` removes the environment; the result goes into this table and the lessons into
   [docs/lessons](../lessons/README.md).

Not covered live yet: `acc` and `prd` (zone-redundant plan, resource locks), the GitHub Actions deploy job of the
current pipeline version (its `dev` environment accepts only `main`), and a message flow in `private_endpoints`
mode, which needs a client inside the virtual network.
