# Microsoft standards

How this repository measures up against Microsoft's published guidance for Terraform on Azure and for the pipelines
that deploy it. Each row links the Microsoft source and says where the repository meets it, or what is still open.
Open items are tracked as work; the [changelog](../../CHANGELOG.md) records when they close.

Status: ✅ met · 🟡 partly met · ❌ not yet · ⚙️ a setting in your Azure DevOps organization or GitHub repository,
documented here but not something code can enforce · ➖ not adopted on purpose.

Sources, read on 2026-12-10:

- [Azure Pipelines security](https://learn.microsoft.com/azure/devops/pipelines/security/overview) and its pages on
  [templates](https://learn.microsoft.com/azure/devops/pipelines/security/templates),
  [resources](https://learn.microsoft.com/azure/devops/pipelines/security/resources),
  [repositories](https://learn.microsoft.com/azure/devops/pipelines/security/secure-access-to-repos) and
  [approvals and checks](https://learn.microsoft.com/azure/devops/pipelines/process/approvals)
- Well-Architected Framework, operational excellence:
  [infrastructure as code](https://learn.microsoft.com/azure/well-architected/operational-excellence/infrastructure-as-code-design),
  [safe deployments](https://learn.microsoft.com/azure/well-architected/operational-excellence/safe-deployments),
  [supply chain](https://learn.microsoft.com/azure/well-architected/operational-excellence/workload-supply-chain)
- [Microsoft cloud security benchmark: DevOps security](https://learn.microsoft.com/security/benchmark/azure/mcsb-devops-security)
- [Connect GitHub Actions to Azure with OpenID Connect](https://learn.microsoft.com/azure/developer/github/connect-from-azure-openid-connect)
- [Terraform testing on Azure](https://learn.microsoft.com/azure/developer/terraform/best-practices-testing-overview)
- [Azure Verified Modules for Terraform](https://azure.github.io/Azure-Verified-Modules/specs/tf/)

## Identity and service connections

| Microsoft guidance | Status | In this repository |
| --- | --- | --- |
| Workload identity federation instead of a client secret ([Pipelines security](https://learn.microsoft.com/azure/devops/pipelines/security/overview#secure-service-connections), [OIDC](https://learn.microsoft.com/azure/developer/github/connect-from-azure-openid-connect)) | ✅ | Both pipelines sign in with OIDC; the app registration has no secret ([setup guide](../setup/README.md)). |
| Store client, tenant and subscription IDs as (environment) secrets in public repositories | ✅ | `secrets.X \|\| vars.X` in `terraform-deploy.yml`; lesson in [docs/lessons](../lessons/README.md). |
| Scope a service connection to a resource group, not broad Contributor on the subscription ([misc](https://learn.microsoft.com/azure/devops/pipelines/security/misc#minimize-the-scope-of-service-connections)) | ❌ | Contributor and RBAC Administrator on the subscription today; resource-group scope is planned. |
| Least privilege for the identity that assigns roles ([delegate role assignments](https://learn.microsoft.com/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-principal-types)) | 🟡 | RBAC Administrator with *Constrain roles and principal types*, built from the [role catalogue](../security/role-assignments.md); the identity can still give a catalogue role to itself. |
| A separate, read-only identity for `plan` | ❌ | Planned: Reader plus write access to `plans/` in the state container. |
| Authorize each pipeline on a service connection, no "Grant access to all pipelines" ([connect to Azure](https://learn.microsoft.com/azure/devops/pipelines/library/connect-to-azure)) | ⚙️ | [Setup guide](../setup/README.md): allow the pipeline when its first run asks. |

## Approvals, checks and branches

| Microsoft guidance | Status | In this repository |
| --- | --- | --- |
| Approvals and checks live on the protected resource, not in YAML ([approvals](https://learn.microsoft.com/azure/devops/pipelines/process/approvals)) | ✅ | Approval on the Azure DevOps environment and required reviewers on the GitHub environment; the deploy applies the reviewed plan file. |
| Branch control (`refs/heads/main`, protected branch) on production service connections and environments | 🟡 | The pipelines stop `prd` from other branches early; the authoritative branch control check and the `<env>-plan` branch policy are setup steps ([role assignments](../security/role-assignments.md)). |
| Exclusive lock so runs on one environment never overlap | 🟡 | GitHub `concurrency` per environment and Terraform state locking; add the *Exclusive lock* check in Azure DevOps. |
| Don't open protected resources to all pipelines | ⚙️ | Per-pipeline authorization of environments, variable groups and connections. |

## Templates, repositories and project settings

| Microsoft guidance | Status | In this repository |
| --- | --- | --- |
| Pin template repositories to a tag ([templates](https://learn.microsoft.com/azure/devops/pipelines/security/templates#extends-templates)) | 🟡 | The examples say to pin; they still point at `main` until the first tagged release with these templates. |
| Use `extends` templates and the *Required template* check | ❌ | The stage template is used with `template:`; an `extends` wrapper is open. |
| Restrict logging commands (`target.settableVariables`) | ❌ | Open: the deploy job sets `TF_OUT_*` variables, which an allow-list can name. |
| Limit job authorization scope, protect repository access, disable classic pipelines, limit queue-time variables, validate shell task arguments, auditing ([overview](https://learn.microsoft.com/azure/devops/pipelines/security/overview), [repositories](https://learn.microsoft.com/azure/devops/pipelines/security/secure-access-to-repos)) | ⚙️ | Organization and project settings; turn them on before using the templates. |
| Don't make secrets available to fork builds | ✅ | Secrets live in protected environments and variable groups; fork pull requests get none. |

## Secrets and state

| Microsoft guidance | Status | In this repository |
| --- | --- | --- |
| No secrets in code or YAML; one secret per value ([overview](https://learn.microsoft.com/azure/devops/pipelines/security/overview#securely-use-variables-and-parameters), [MCSB DS-3](https://learn.microsoft.com/security/benchmark/azure/mcsb-devops-security#ds-3-secure-devops-infrastructure)) | 🟡 | No secrets in code; GitHub takes secret Terraform variables as one JSON secret (`TF_VARS_JSON`), Azure DevOps as one variable per value. |
| Treat saved plan files as sensitive ([terraform plan](https://developer.hashicorp.com/terraform/cli/commands/plan)) | ✅ | Plans are stored next to the state (Entra ID only), deleted after apply and removed by a lifecycle rule otherwise; never a pipeline artifact. |
| State storage without Shared Key, access by Entra ID only | ✅ | [Setup guide](../setup/README.md), `use_azuread_auth=true`. |
| Managed identities instead of connection strings ([Service Bus](https://learn.microsoft.com/azure/service-bus-messaging/disable-local-authentication), [Functions storage](https://learn.microsoft.com/azure/azure-functions/functions-reference#connecting-to-host-storage-with-an-identity)) | 🟡 | Function Apps reach Service Bus, Key Vault and their storage with managed identities; Service Bus still allows SAS keys by default. |

## Supply chain and scanning

| Microsoft guidance | Status | In this repository |
| --- | --- | --- |
| No "latest": pin tools and providers to tested versions ([IaC design](https://learn.microsoft.com/azure/well-architected/operational-excellence/infrastructure-as-code-design#use-native-and-industry-standard-tools)) | 🟡 | Terraform and providers are pinned by range, Azure DevOps installs an exact Terraform version with its checksum; the provider lock file is not committed yet and GitHub Actions are pinned to tags, not commit SHAs. |
| Track and update dependencies (Dependabot) ([MCSB DS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-devops-security#ds-2-ensure-software-supply-chain-security)) | ❌ | Open: Dependabot for GitHub Actions, NuGet and Terraform. |
| Secret scanning and IaC scanning as gates ([MCSB DS-4](https://learn.microsoft.com/security/benchmark/azure/mcsb-devops-security#ds-4-integrate-static-application-security-testing-into-devops-pipeline), [IaC design](https://learn.microsoft.com/azure/well-architected/operational-excellence/infrastructure-as-code-design#enforce-security-in-iac-code)) | 🟡 | GitHub secret scanning covers the public repository; an IaC scanner (Checkov or Trivy) in CI is open. |
| Audit logs of the CI/CD tooling ([MCSB DS-7](https://learn.microsoft.com/security/benchmark/azure/mcsb-devops-security#ds-7-enable-logging-and-monitoring-in-devops)) | ⚙️ | Azure DevOps auditing and the subscription Activity log ([role assignments](../security/role-assignments.md)). |

## Infrastructure as code and safe deployment

| Microsoft guidance | Status | In this repository |
| --- | --- | --- |
| All changes through code and pipelines, declarative tools ([IaC design](https://learn.microsoft.com/azure/well-architected/operational-excellence/infrastructure-as-code-design)) | ✅ | Terraform only; the pipelines apply the reviewed plan. |
| Same code for every environment, differences as parameters | ✅ | One root module, `environments/<env>.tfvars`. |
| Layered pipelines by rate of change | ✅ | Shared, workload and application layers ([README](../../README.md)); the example keeps them in one state so it can be planned in one go. |
| Progressive exposure with quality gates between stages ([safe deployments](https://learn.microsoft.com/azure/well-architected/operational-excellence/safe-deployments)) | 🟡 | `dev → tst → acc → prd` with a plan and an approval per stage; automated health gates between stages are open. |
| Test deployments and rollback | 🟡 | Every change is deployed and destroyed live ([live tests](../testing/live-tests.md)); a rollback drill is open. |

## Testing

| Microsoft guidance | Status | In this repository |
| --- | --- | --- |
| `terraform validate` and formatting in CI ([testing](https://learn.microsoft.com/azure/developer/terraform/best-practices-testing-overview)) | ✅ | `terraform` workflow and `scripts/validate.sh`. |
| Unit tests that assert plan values | ✅ | `terraform test` with mocked providers for the example, the networking composite, `function_app_stack`, `function_app_linux`, `iam` and the role catalogue. |
| Compliance tests for policy rules | 🟡 | Role catalogue check in CI; security assertions per network mode in the example test. |
| End-to-end: deploy, verify, destroy | ✅ | [Live tests](../testing/live-tests.md). |

## Azure Verified Modules

[Azure Verified Modules](https://azure.github.io/Azure-Verified-Modules/specs/tf/) (AVM) is Microsoft's specification
for Terraform modules. This repository follows its conventions where they matter to an integration platform, but it
is not an AVM module set: AVM now requires the `Azure/azapi` provider for every control-plane resource
([TFFR3](https://azure.github.io/Azure-Verified-Modules/spec/TFFR3)), while these modules are built on `azurerm`.

| AVM requirement | Status | In this repository |
| --- | --- | --- |
| Provider and Terraform versions with a minimum and a maximum major ([TFNFR26](https://azure.github.io/Azure-Verified-Modules/spec/TFNFR26), [TFNFR25](https://azure.github.io/Azure-Verified-Modules/spec/TFNFR25)) | 🟡 | Providers have both bounds; `required_version` has a minimum (1.9) and no maximum, AVM asks for 1.11 or later. |
| `count` only for conditional resources, `for_each` keys known at plan ([TFNFR7](https://azure.github.io/Azure-Verified-Modules/spec/TFNFR7)) | 🟡 | A repository rule ([skill](../../skills/azure-terraform-module/SKILL.md)); `iam` still keys role assignments by list index. |
| Standard interfaces: `lock`, `role_assignments`, `diagnostic_settings`, `private_endpoints`, `managed_identities`, `tags` ([interfaces](https://azure.github.io/Azure-Verified-Modules/specs/tf/interfaces/)) | 🟡 | The same features exist, with this repository's own input shapes (`diagnostics_enabled`, `private_endpoint`, ...). |
| Secure, WAF-aligned defaults ([SFR2](https://azure.github.io/Azure-Verified-Modules/spec/SFR2)) | 🟡 | TLS 1.2, HTTPS only, RBAC Key Vault, managed identity storage, no basic publishing; Service Bus SAS and Key Vault purge protection are not yet on by default. |
| Outputs with descriptions, sensitive values marked ([SNFR26](https://azure.github.io/Azure-Verified-Modules/spec/SNFR26)) | 🟡 | Sensitive outputs are marked; not every output has a description. |
| Telemetry on by default ([SFR3](https://azure.github.io/Azure-Verified-Modules/spec/SFR3)) | ➖ | Not adopted: this repository collects no usage data. |
