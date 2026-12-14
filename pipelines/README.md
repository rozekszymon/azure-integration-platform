# Deployment pipelines for Terraform

Ready-made pipelines that deploy a Terraform root module (and the code that runs on it) through
`dev -> tst -> acc -> prd`, for **GitHub Actions** and **Azure DevOps**. Both follow the same flow,
which is the flow of a typical Bicep setup with shared templates, only with `terraform plan` and
`terraform apply` in place of `az deployment sub create`:

![Terraform deployment pipelines](../docs/diagrams/terraform-pipelines.png)

Source: [terraform-pipelines.drawio](../docs/diagrams/terraform-pipelines.drawio).

* **Plan, then apply the same plan.** The plan file is published as an artifact and applied as is
  after approval, so what was reviewed is what runs. Terraform refuses a stale plan.
* **Approvals live in the platform.** GitHub Environments or Azure DevOps Environments hold the
  reviewers and checks. The pipeline only points at them.
* **No secrets for Azure.** Both use OIDC / workload identity federation. In Azure DevOps the
  provider refreshes the ID token itself, so long applies do not time out.
* **Two switches**, as in the Bicep templates: `ProvisionInfra` (plan and apply) and
  `DeployApplication` (build and deploy code). Code-only releases skip the apply but still read
  the app names from `terraform output`.
* **Per-environment settings** in `environments/<env>.tfvars` next to the root module (the
  Terraform version of `environments/<env>.bicepparam`). Secrets never go there.

| Concept | Bicep pipeline | These pipelines |
| --- | --- | --- |
| Parameters per environment | `environments/<env>.bicepparam` | `environments/<env>.tfvars` |
| Deploy infrastructure | `az deployment sub create` | `terraform plan` + `terraform apply tfplan` |
| Values for the app deploy | `az deployment sub show --query properties.outputs` | `terraform output -json` |
| State | Azure deployment history | `azurerm` backend, one blob per environment |
| Secret parameters | `--parameters secret=$(Secret)` | `TF_VAR_<name>` from a variable group or environment secret |

## Files

| Path | What it is |
| --- | --- |
| [`.github/workflows/terraform-deploy.yml`](../.github/workflows/terraform-deploy.yml) | Reusable GitHub workflow for one environment: plan, approval, apply, optional function app deploy |
| [`github/deploy-integration-platform.yml`](github/deploy-integration-platform.yml) | Example caller: build, plan on pull requests, `dev -> prd` on main |
| [`azure-devops/templates/stages.yml`](azure-devops/templates/stages.yml) | Stage template: `Plan_<env>` + `Deploy_<env>` for every entry in `Stages` |
| [`azure-devops/templates/terraform-cli.yml`](azure-devops/templates/terraform-cli.yml) | Runs a Terraform script as an ARM service connection (OIDC with token refresh) |
| [`azure-devops/templates/terraform-install.yml`](azure-devops/templates/terraform-install.yml) | Installs an exact Terraform version and checks its SHA256 |
| [`azure-devops/examples/integration-platform/`](azure-devops/examples/integration-platform/) | Example `pipeline.yml` and `application.yml` step template |
| [`scripts/deployer-firewall.sh`](scripts/deployer-firewall.sh) | Adds the agent IP to the storage and Key Vault firewalls in the `deployer_firewalls` output around apply, and to the SCM sites in `deployer_scm_sites` around the code deploy, then removes it |

The examples deploy [`terraform/examples/integration_platform`](../terraform/examples/integration_platform),
which has a partial `backend "azurerm" {}` block and `environments/{dev,tst,acc,prd}.tfvars`.

## One-time setup in Azure

Step-by-step with commands and screenshots: [docs/setup](../docs/setup/README.md).

![Pipeline identity](../docs/diagrams/pipeline-identity.png)

Source: [pipeline-identity.drawio](../docs/diagrams/pipeline-identity.drawio).

1. **State storage**: a storage account with a blob container (for example `tfstate`), shared key
   access off. Give each deployment identity *Storage Blob Data Contributor* on the container.
2. **Deployment identity per environment**: an app registration or user-assigned managed identity
   with the roles the root module needs on its subscription (for the example: *Contributor* plus
   *Role Based Access Control Administrator*, limited to the role catalogue and to groups and service
   principals: `scripts/setup/delegate-role-assignments.sh`, see [docs/security](../docs/security/role-assignments.md)).
3. **Federated credentials** on that identity:
   * GitHub: issuer `https://token.actions.githubusercontent.com`, subjects
     `repo:<owner>@<owner-id>/<repo>@<repo-id>:environment:<env>-plan` and `...:environment:<env>`
     (immutable subject format for repositories created or renamed after 15 July 2026, older ones use
     `repo:<owner>/<repo>:environment:<env>`; see [docs/setup](../docs/setup/README.md#federated-credentials-oidc)).
   * Azure DevOps: create the service connection as *Azure Resource Manager, Workload identity
     federation*; Azure DevOps shows the issuer and subject to add.

## GitHub Actions

1. Create two environments per stage: `<env>-plan` (no reviewers) and `<env>` (required reviewers,
   deployment branches: `main`).
2. Add the settings (environment level, or repository level when shared): `AZURE_CLIENT_ID`,
   `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `TFSTATE_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT`,
   `TFSTATE_CONTAINER`. The workflow reads each one from a secret first and falls back to a variable.
   In a **public repository** store `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` and
   `TFSTATE_STORAGE_ACCOUNT` as secrets: variables are printed in plain text in the run logs (step
   environment, `terraform apply` resource IDs), secrets are masked.
3. Secret Terraform variables: none in the example, because every connection uses a managed identity. If a
   root module of yours needs one (a key of an external API), add one secret `TF_VARS_JSON` in `<env>-plan`,
   for example `{"external_api_key": "..."}`: each key becomes `TF_VAR_<key>` for the plan and every value is
   masked in logs. Declare such a variable `ephemeral = true` and write it with a write-only argument
   (`value_wo`), so it never reaches the plan file or the state; an ephemeral value must then be given to the
   apply job too. The plan is never a workflow artifact either way. It is stored next to the state (`plans/<state key>/<run>.tar`,
   Entra ID only) and deleted after apply; see the lifecycle rule in [docs/setup](../docs/setup/README.md#1-terraform-state-storage).
   The run summary lists only the resource addresses and actions, no attribute values.
4. Copy [`github/deploy-integration-platform.yml`](github/deploy-integration-platform.yml) to
   `.github/workflows/` and pin the reusable workflow to a tag or commit SHA.

Pull requests get a plan for `dev` in the run summary. Pushes to `main` go through all stages.
*Run workflow* has the `provision_infra` and `deploy_application` switches.

Behind a storage or Key Vault firewall (`network_mode` other than `public`), set
`open_data_plane_firewalls: true`: the deploy job allows the runner's public IP on the firewalls listed in the
root module's `deployer_firewalls` output just before `terraform apply` and removes it in an always-run step.
For the code deploy it also allows the IP on the SCM (Kudu) sites in `deployer_scm_sites` (with
`network_mode = private_endpoints` the apps deny all public traffic), after apply, and removes that rule as well.
In Azure DevOps the same switch is `OpenDataPlaneFirewalls`, and non-secret variables such as `network_mode` go in `TfVars`. Production setups should run the agent inside the
network instead: see [docs/networking.md](../docs/networking.md).

## Azure DevOps

1. Create a GitHub service connection to read the templates from this repository (or copy the
   `templates/` folder into your own templates repository and change the `resources` block).
2. Create one *Azure Resource Manager* service connection per environment (workload identity federation).
3. Create Environments (`integration-platform-dev`, ...) and put approvals and checks on them.
4. Create variable groups `<VariableGroupName>-<stage>` with `TFSTATE_RESOURCE_GROUP`,
   `TFSTATE_STORAGE_ACCOUNT`, `TFSTATE_CONTAINER` and the secret `TF_VAR_<name>` values listed in
   `TfVarSecrets`. Secret variables are not passed to scripts automatically, so the list is required.
5. Copy [`pipeline.yml` and `application.yml`](azure-devops/examples/integration-platform/), fill in
   the `<...>` placeholders and create the pipeline.

`stages.yml` parameters:

| Parameter | Default | Meaning |
| --- | --- | --- |
| `Stages` | | List of `{stage, environment, serviceConnection, dependsOn}`. `dependsOn` is `Build` or `Deploy_<previous stage>`. |
| `WorkingDirectory` | | Root module path in the repository. |
| `StateKeyPrefix` | `""` | State blob is `<prefix><stage>.tfstate`. |
| `VariableGroupName` | `""` | Links `<name>-<stage>` to every stage. |
| `TfVarSecrets` | `[]` | Names of secret Terraform variables mapped from `TF_VAR_<name>`. |
| `ProvisionInfra` | `true` | Plan and apply. Off: only outputs are read for the app deploy. |
| `DeployApplication` | `true` | Run `DeployApplicationTemplate` after apply. |
| `ApplicationOutputs` | `[]` | List the Terraform outputs needed by application tasks. Only non-sensitive resource names are exported as `TF_OUT_<name>`. |
| `DeployApplicationTemplate` | `""` | Step template, gets `environment` and `serviceConnection`; outputs are in `$(TF_OUT_<name>)`. |
| `TerraformVersion` | `1.17.3` | Exact version, verified against HashiCorp's SHA256SUMS. |
| `Pool` | `vmImage: ubuntu-latest` | Agent pool for the Terraform stages. |

When a plan has no changes and `DeployApplication` is off, `Deploy_<stage>` is skipped and nobody is
asked for an approval.

## Status

The GitHub workflows are linted with actionlint in CI. Neither pipeline has been run against a real
Azure subscription or Azure DevOps organization from this repository, so treat the first run in a
sandbox subscription as part of the setup.
