# Live tests on Azure

Everything in this repository that deploys is tested on a real Azure subscription before it is merged, through the
same pipelines you would use: GitHub Actions and Azure DevOps (workload identity federation, plan, approval, apply).
Mocked `terraform test` runs in CI on every pull request; this page lists what was proven live on top of that.
What each test taught us is written as rules in [docs/lessons](../lessons/README.md).

| Date | Pipeline | What was deployed | Verified |
| --- | --- | --- | --- |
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
