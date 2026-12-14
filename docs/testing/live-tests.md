# Live tests on Azure

Everything in this repository that deploys is tested on a real Azure subscription before it is merged, through the
same pipelines you would use: GitHub Actions and Azure DevOps (workload identity federation, plan, approval, apply).
Mocked `terraform test` runs in CI on every pull request; this page lists what was proven live on top of that.
What each test taught us is written as rules in [docs/lessons](../lessons/README.md).

| Date | Pipeline | What was deployed | Verified |
| --- | --- | --- | --- |
| 2026-12-14 | Azure DevOps | Security first, block 3: API Management (Developer) with an OAuth API, app roles `Orders.Read`/`Orders.Write`, assignment required | No token: 401. Token for another audience or a malformed one: 401. Caller with `Orders.Read` only: `GET` 200, `POST` 403. A client without an assigned role cannot get a token. Destroyed and purged. |
| 2026-12-14 | Azure DevOps | Security first, block 2: resource group vending, separate plan and deploy identities | The vending pipeline created 4 resource groups with owner and cost tags and 12 role assignments; the deploy identity has nothing on the subscription. The example (37 resources plus both apps) deployed with Contributor on those groups only, 120 orders delivered, 0 dead letters. `rbac-condition-check` 7/7 on a resource group. Plan with *Terraform Plan Reader* refreshed all 37 resources (plain Reader is refused on Function App settings). |
| 2026-12-14 | Azure DevOps | Security first, block 1: keyless example (local auth off, shared key off, declared connections, write-only secrets) | 100 of 100 orders delivered, 0 dead letters. A SAS token is refused with 401 and the refusal is in Log Analytics; storage refuses a shared key; Key Vault in RBAC mode, firewall Deny. The publisher holds only *Azure Service Bus Data Sender* on its topic, the subscriber only *Data Receiver* on its own subscription. Destroyed (41 resources). |
| 2026-12-11 | Azure DevOps | Condition with self-exclusion; owner lock script; example on `main` | `rbac-condition-check` 7/7: the identity could not give itself Reader, User Access Administrator, Storage Blob Data Owner or Key Vault Secrets User, nor a catalogue role to a user; it could give itself Key Vault Secrets Officer (`self_assignable`) and a catalogue role to a service principal, both removed again. `lock-resource-groups` locked a test group, its delete was refused with `ScopeLocked`, then unlocked and deleted. The full example (51 resources) applied with the new condition, 100 of 100 orders delivered, 0 dead letters. |
| 2026-12-10 | Azure DevOps | Example, `network_mode` `public` then `private_endpoints`, from a feature branch | The plan is stored next to the state and deleted after apply, also after a failed apply; nothing but the readable plan is a pipeline artifact. Both Function App hosts run on managed identity storage with Shared Key off. 200 orders published and drained, no dead letters. In `private_endpoints` both apps and their SCM sites answer 403 from the internet, the code deploy went through a temporary SCM rule for the agent, no IP rules were left behind. `terraform destroy` removed all 87 resources. |
| 2026-12-09 | Azure DevOps | Pipeline identity with *RBAC Administrator* and the *Constrain roles and principal types* condition | The identity could not give itself Reader or User Access Administrator, nor a catalogue role to a user; it could add and remove a catalogue role for a service principal. The full example deployed with the condition in place. |
| 2026-12-08 | GitHub Actions, Azure DevOps | Example in `public`, `service_endpoints` and `private_endpoints` | Service Bus, Key Vault and storage locked to the app subnet or to private endpoints with private DNS; the agent IP opened on the data-plane firewalls only around apply and removed afterwards (0 rules left on three resources). Always On keeps Service Bus triggers alive on Dedicated plans. |
| 2026-12-07 | Azure DevOps | Example and both sample apps | First end-to-end run of the stage templates: plan, approval, apply, app deploy by artifact name. |
| 2026-12-06 | GitHub Actions | Example and both sample apps, `public` | 10,000 orders accepted in 30 s and drained by one Basic-plan subscriber at about 26 messages per second, every call, `sent` count, MessageId and dead letter verified ([load test](../../tools/loadtest/README.md)). |

## 2026-12-14: security first

Every check of the three blocks, with a screenshot each (IDs blurred): [security-evidence.md](security-evidence.md).

## How a live test runs

1. The change goes to a branch; CI runs `fmt`, `validate`, the role catalogue check and the mocked `terraform test`.
2. The Azure DevOps example pipeline (`pipelines/azure-devops/deploy-example.yml`) plans the branch into the `dev`
   environment, a person approves, the pipeline applies the saved plan and deploys the sample apps.
3. The deployed environment is checked from the outside: app settings, role assignments, firewalls and access
   restrictions, function hosts, a message flow through Service Bus, logs in Application Insights.
4. `terraform destroy` removes the environment; the result goes into this table and the lessons into
   [docs/lessons](../lessons/README.md).

Not covered live yet: API Management gateway logs and the Azure Policy layer (next release), `acc` and `prd` (zone-redundant plan, resource locks), the GitHub Actions deploy job of the
current pipeline version (its `dev` environment accepts only `main`), and a message flow in `private_endpoints`
mode, which needs a client inside the virtual network.
