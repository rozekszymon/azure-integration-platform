# Connecting the pipelines to Azure

This guide sets up everything the Terraform pipelines in [`pipelines/`](../../pipelines/README.md) need
to deploy to a real Azure subscription, with **no client secrets anywhere**:

1. Terraform state storage
2. One app registration (the deployment identity) and its Azure roles
3. GitHub Actions: federated credentials (OIDC) and environments
4. Azure DevOps: a workload identity federation service connection, environments and variable groups

The screenshots come from the real setup used to test this repository. Tenant, subscription and
object IDs, the storage account name and the account e-mail are blurred. Replace every `<...>` value
with your own.

![Pipeline identity](../diagrams/pipeline-identity.png)

Source: [pipeline-identity.drawio](../diagrams/pipeline-identity.drawio).

## What you need

| | |
| --- | --- |
| Azure | A subscription where you are *Owner* (or *Contributor* + *Role Based Access Control Administrator*) and permission to create app registrations in the tenant. |
| GitHub | Admin rights on the repository (environments, variables, secrets). |
| Azure DevOps | Project Administrator on the project, and one Microsoft-hosted parallel job for private projects ([parallel jobs](https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs)). |
| Tools | Azure CLI 2.60+, logged in to the right tenant: check `az account show` before every change. |

All commands below use Bash and these variables:

```bash
SUBSCRIPTION_ID=<subscription-id>
TENANT_ID=$(az account show --query tenantId -o tsv)
LOCATION=westeurope
STATE_RG=rg-iac-tfstate-weu
STATE_SA=<globally-unique-storage-account-name>   # 3-24 lowercase letters and digits
APP_NAME=sp-azure-integration-platform-dev
GITHUB_REPO=<owner>/<repo>
```

> Several Azure accounts on one machine? Give each its own CLI profile, for example
> `export AZURE_CONFIG_DIR=~/.azure-personal`, so a command never lands in the wrong tenant.

## 1. Terraform state storage

A storage account with one blob container. Shared key (access key) authorization is off, so the
pipelines and you reach the state only with Entra ID tokens
([store Terraform state in Azure Storage](https://learn.microsoft.com/en-us/azure/developer/terraform/store-state-in-azure-storage),
[prevent Shared Key authorization](https://learn.microsoft.com/en-us/azure/storage/common/shared-key-authorization-prevent),
[`azurerm` backend](https://developer.hashicorp.com/terraform/language/backend/azurerm)).

```bash
az account set --subscription "$SUBSCRIPTION_ID"
az group create -n "$STATE_RG" -l "$LOCATION"
az storage account create -n "$STATE_SA" -g "$STATE_RG" -l "$LOCATION" \
  --sku Standard_LRS --kind StorageV2 --min-tls-version TLS1_2 \
  --allow-blob-public-access false --allow-shared-key-access false
az storage container create -n tfstate --account-name "$STATE_SA" --auth-mode login
```

![Storage account configuration: anonymous access and account key access disabled](images/05-tfstate-storage-configuration.png)

![The tfstate container](images/06-tfstate-container.png)

The pipelines run `terraform init` with `-backend-config` values and `use_azuread_auth=true`; each
root module and environment gets its own blob (`integration_platform-dev.tfstate`, ...).

The reviewed plan waits for approval in the same container (`plans/<state key>/<run>.tar`), not as a pipeline
artifact: a plan file holds secret values in cleartext
([`terraform plan -out`](https://developer.hashicorp.com/terraform/cli/commands/plan)), and anyone with read access
to a public GitHub repository can download its workflow artifacts. The deploy job deletes the plan after apply. A
lifecycle rule removes plans that were never applied (rejected or timed-out approvals); a new rule can take up to
24 hours to start ([lifecycle management](https://learn.microsoft.com/en-us/azure/storage/blobs/lifecycle-management-overview)):

```bash
az storage account management-policy create -g "$STATE_RG" --account-name "$STATE_SA" --policy '{
  "rules": [{
    "enabled": true, "name": "delete-unapplied-plans", "type": "Lifecycle",
    "definition": {
      "filters": { "blobTypes": ["blockBlob"], "prefixMatch": ["tfstate/plans/"] },
      "actions": { "baseBlob": { "delete": { "daysAfterCreationGreaterThan": 3 } } }
    }
  }]
}'
```

## 2. App registration (deployment identity)

One app registration per environment is the safest split. For a single test environment one is
enough. It needs **no** client secret, certificate or redirect URI: the pipelines prove who they are
with federated credentials
([register an application](https://learn.microsoft.com/en-us/entra/identity-platform/quickstart-register-app)).

```bash
APP_ID=$(az ad app create --display-name "$APP_NAME" --sign-in-audience AzureADMyOrg --query appId -o tsv)
az ad sp create --id "$APP_ID"
SP_OBJECT_ID=$(az ad sp show --id "$APP_ID" --query id -o tsv)
```

![App registration overview: single tenant, no client credentials](images/01-app-registration-overview.png)

What it should look like:

| Setting | Value |
| --- | --- |
| Supported account types | *My organization only* (single tenant) |
| Client credentials | none: no secrets, no certificates |
| Federated credentials | one per GitHub environment and one per Azure DevOps service connection (sections 3 and 4) |
| API permissions | none needed |

### Azure roles

| Role | Scope | Why |
| --- | --- | --- |
| Contributor | the project's resource groups (created by the vending pipeline); subscription only for the quick start with `create_resource_groups = true` | create and change the resources |
| Storage Blob Data Contributor | the `tfstate` container (or state storage account) | read and write the state blob |
| Role Based Access Control Administrator, **with a condition** | subscription | the modules create role assignments for the managed identities, but only for the data roles listed below |

```bash
az role assignment create --assignee-object-id "$SP_OBJECT_ID" --assignee-principal-type ServicePrincipal \
  --role Contributor --scope "/subscriptions/$SUBSCRIPTION_ID"

az role assignment create --assignee-object-id "$SP_OBJECT_ID" --assignee-principal-type ServicePrincipal \
  --role "Storage Blob Data Contributor" \
  --scope "$(az storage account show -n "$STATE_SA" -g "$STATE_RG" --query id -o tsv)/blobServices/default/containers/tfstate"
```

![Contributor and RBAC Administrator on the subscription](images/03-subscription-iam-sp.png)

> **Least privilege (recommended).** Don't keep Contributor on the subscription. Let the resource group vending
> pipeline create the groups and give this identity Contributor on them only, with a second identity holding
> Terraform Plan Reader (Reader + reading app settings) for `terraform plan`: [docs/security/pipeline-identities.md](../security/pipeline-identities.md)
> (setup: `scripts/setup/delegate-resource-group-vending.sh` / `.ps1`, pipeline `resource-groups.yml`).
> Once the groups exist, remove the subscription assignment.

The RBAC Administrator role gets the Microsoft condition *Constrain roles and principal types*
([example](https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-principal-types)):
the identity may add and remove assignments only for the roles of the
[role catalogue](../../terraform/modules/basic/role_catalogue/roles.json), and only for groups and service
principals. The script builds the condition from the catalogue, checks the role IDs against Azure, creates or
updates the assignment and fails if the identity also holds Owner or User Access Administrator:

```bash
SP_OBJECT_ID=$SP_OBJECT_ID SCOPE="/subscriptions/$SUBSCRIPTION_ID" EXPECTED_TENANT_ID=$TENANT_ID \
  ./scripts/setup/delegate-role-assignments.sh            # add --dry-run to only print the condition
```

On Windows, the same in PowerShell (no bash or jq needed):

```powershell
./scripts/setup/delegate-role-assignments.ps1 -SpObjectId $spObjectId -Scope "/subscriptions/$subscriptionId" `
  -ExpectedTenantId $tenantId            # add -DryRun to only print the condition
```

- Azure Service Bus Data Sender, Azure Service Bus Data Receiver
- Key Vault Secrets Officer, Key Vault Secrets User
- Storage Blob Data Owner, Storage Queue Data Contributor, Storage Table Data Contributor
- Monitoring Metrics Publisher

![Condition limited to eight data roles](images/04-rbac-admin-condition-roles.png)

In the portal the same condition is *Subscription > Access control (IAM) > Add role assignment > Role Based
Access Control Administrator > Conditions > Constrain roles and principal types*. With it the identity can
never grant itself or anyone else Owner, Contributor or User Access Administrator, never give a role to a
single user, and never give **itself** any role except *Key Vault Secrets Officer* (marked `self_assignable` in
the catalogue; Terraform needs it on the vaults it writes secrets to). Re-run the script after updating the
repository so an existing assignment gets the self-exclusion. Why and how this follows the Microsoft guidance, with the remaining risks:
[docs/security/role-assignments.md](../security/role-assignments.md).

## 3. GitHub Actions

### Federated credentials (OIDC)

GitHub issues a short-lived OIDC token for each job; Entra ID exchanges it for an Azure token when the
token's subject matches a federated credential
([connect from GitHub with OpenID Connect](https://learn.microsoft.com/en-us/azure/developer/github/connect-from-azure-openid-connect),
[workload identity federation](https://learn.microsoft.com/en-us/entra/workload-id/workload-identity-federation-create-trust)).
The workflows run plan and apply in two different GitHub environments, so the app needs two
credentials per stage:

```bash
# Immutable subject format: owner and repository names carry their numeric IDs
OWNER_ID=$(gh api "repos/$GITHUB_REPO" --jq .owner.id)
REPO_ID=$(gh api "repos/$GITHUB_REPO" --jq .id)
SUBJECT_PREFIX="repo:${GITHUB_REPO%/*}@$OWNER_ID/${GITHUB_REPO#*/}@$REPO_ID"

for ENV in dev-plan dev; do
  az ad app federated-credential create --id "$APP_ID" --parameters "{
    \"name\": \"github-$ENV\",
    \"issuer\": \"https://token.actions.githubusercontent.com\",
    \"subject\": \"$SUBJECT_PREFIX:environment:$ENV\",
    \"audiences\": [\"api://AzureADTokenExchange\"],
    \"description\": \"GitHub Actions $GITHUB_REPO environment $ENV\"
  }"
done
```

![Federated credentials for GitHub and Azure DevOps](images/02-federated-credentials.png)

The subject must match exactly. Repositories created, renamed or transferred after 15 July 2026 (and
those that opted in) get immutable IDs in the subject, `repo:<owner>@<owner-id>/<repo>@<repo-id>:environment:<env>`,
so a recycled repository name cannot inherit another one's access. A fork or copy of this repository created today
uses the new format. Older repositories keep `repo:<owner>/<repo>:environment:<env>` until they opt in ([GitHub changelog](https://github.blog/changelog/2026-04-23-immutable-subject-claims-for-github-actions-oidc-tokens),
[migrate federated credentials to immutable subjects](https://learn.microsoft.com/en-us/entra/workload-id/workload-identities-github-immutable-subjects)).
A credential with the wrong format fails with `AADSTS700213: No matching federated identity record
found`; the error message shows the exact subject to register.
A job without `environment:` has a branch or pull request subject and is refused as well.

### Environments, variables and the secret

*Settings > Environments* ([manage environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)):

| Environment | Protection | Used by |
| --- | --- | --- |
| `dev-plan` | none | `terraform plan` (runs on pull requests too) |
| `dev` | required reviewers, deployment branches: `main` only | `terraform apply` of the reviewed plan, app deploy |

![Two environments per stage](images/07-github-environments.png)

![Required reviewers on dev](images/08a-github-env-dev-reviewers.png)

![Only main may deploy to dev](images/08b-github-env-dev-branches.png)

Variables on both environments (they are IDs, not secrets, but keep them out of the code):
`AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `TFSTATE_RESOURCE_GROUP`,
`TFSTATE_STORAGE_ACCOUNT`, `TFSTATE_CONTAINER`.

![Environment variables](images/08c-github-env-dev-variables.png)

The example needs no secret Terraform variables: every connection uses a managed identity. A root module that
does need one puts it into one secret `TF_VARS_JSON` on `dev-plan` (the plan job turns every key into
`TF_VAR_<key>` and masks the values) and declares it `ephemeral` with a write-only argument, so it never reaches the
plan file or the state ([pipelines/README.md](../../pipelines/README.md)). With the GitHub CLI:

```bash
for ENV in dev-plan dev; do
  gh api -X PUT "repos/$GITHUB_REPO/environments/$ENV" >/dev/null
  gh variable set AZURE_CLIENT_ID --env "$ENV" --body "$APP_ID"
  gh variable set AZURE_TENANT_ID --env "$ENV" --body "$TENANT_ID"
  gh variable set AZURE_SUBSCRIPTION_ID --env "$ENV" --body "$SUBSCRIPTION_ID"
  gh variable set TFSTATE_RESOURCE_GROUP --env "$ENV" --body "$STATE_RG"
  gh variable set TFSTATE_STORAGE_ACCOUNT --env "$ENV" --body "$STATE_SA"
  gh variable set TFSTATE_CONTAINER --env "$ENV" --body tfstate
done
```

Reviewers and the `main` branch rule are quickest to set in the web UI, as in the screenshots.

Then run **Actions > deploy-example > Run workflow** on `main`.

## 4. Azure DevOps

### Repository

Azure Pipelines can read YAML straight from GitHub (GitHub service connection), or from an Azure Repos
copy ([import a Git repository](https://learn.microsoft.com/en-us/azure/devops/repos/git/import-git-repository)).
The test project uses an imported copy:

![Imported repository in Azure Repos](images/10-ado-repo-imported.png)

### Service connection with workload identity federation

*Project settings > Service connections > New > Azure Resource Manager > Workload identity federation
(manual)*, so it reuses the app registration from section 2 instead of creating a new one
([manual workload identity service connection](https://learn.microsoft.com/en-us/azure/devops/pipelines/release/configure-workload-identity),
[connect to Azure](https://learn.microsoft.com/en-us/azure/devops/pipelines/library/connect-to-azure)):

1. Name it `sc-azure-iac-dev`, pick the subscription scope and fill in the tenant ID and the app's
   client ID.
2. Azure DevOps shows an **Issuer** and a **Subject identifier**. Add them to the app registration as a
   federated credential:

   ```bash
   az ad app federated-credential create --id "$APP_ID" --parameters '{
     "name": "ado-sc-azure-iac-dev",
     "issuer": "<issuer shown by Azure DevOps>",
     "subject": "<subject identifier shown by Azure DevOps>",
     "audiences": ["api://AzureADTokenExchange"],
     "description": "Azure DevOps service connection sc-azure-iac-dev"
   }'
   ```

3. Verify and save. Allow the pipeline to use the connection when the first run asks.

![Service connection with the workload identity federation details](images/09-ado-service-connection-wif.png)

The Terraform templates use the connection through `AzureCLI@2` with `addSpnToEnvironment` and set
`ARM_OIDC_AZURE_SERVICE_CONNECTION_ID` and `ARM_OIDC_REQUEST_TOKEN`, so the azurerm provider can
refresh the ID token during long applies
([azurerm OIDC guide](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/guides/service_principal_oidc)).

### Environment with an approval

*Pipelines > Environments > New environment* `integration-platform-dev`, then *Approvals and checks >
Approvals* ([approvals and checks](https://learn.microsoft.com/en-us/azure/devops/pipelines/process/approvals)).
The deploy stage waits here after the plan is published.

![Approval on the environment](images/11-ado-environment-approvals.png)

### Variable group

*Pipelines > Library > + Variable group* `integration-platform-dev` with `TFSTATE_RESOURCE_GROUP`,
`TFSTATE_STORAGE_ACCOUNT` and `TFSTATE_CONTAINER`; no secrets ([variable groups](https://learn.microsoft.com/en-us/azure/devops/pipelines/library/variable-groups)).
The name is `<VariableGroupName>-<stage>`, as `stages.yml` expects.

![Variable group](images/12-ado-variable-group.png)

### Pipeline

*Pipelines > New pipeline > Azure Repos Git > Existing YAML file* `/pipelines/azure-devops/deploy-example.yml`.
It is manual only (`trigger: none`) and shares the state blob with the GitHub workflow, so both
platforms manage the same resources.

![deploy-example pipeline](images/13-ado-pipeline.png)

Private projects get no free Microsoft-hosted job unless the free grant was requested; without one,
runs queue forever.

![Parallel jobs](images/15-ado-parallel-jobs.png)

### Resource locks for acc and prd (owner only)

The pipeline identity cannot create or delete locks (`Microsoft.Authorization/locks/*` is not in *Contributor*
or *RBAC Administrator*), so the modules don't lock anything by default. After the first successful apply of a
production-like environment, the subscription owner locks its resource groups
([lock resources](https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/lock-resources)):

```powershell
./scripts/setup/lock-resource-groups.ps1 -ExpectedTenantId $tenantId -ResourceGroup rg-orders-prd-weu, rg-integration-prd-weu
```

A *CanNotDelete* lock blocks deleting anything in the group, role assignments included. Before an apply that
replaces or removes resources there, remove it with `-Remove` (`--remove` in bash) and lock again afterwards.

## Checklist

- [ ] `az account show` shows the intended tenant and subscription
- [ ] State storage: shared key access disabled, container `tfstate`, lifecycle rule for `tfstate/plans/`
- [ ] App registration: single tenant, no secrets, federated credentials for `<env>-plan`, `<env>` and the Azure DevOps connection
- [ ] Roles: Contributor, Storage Blob Data Contributor on state, RBAC Administrator with the condition from `scripts/setup/delegate-role-assignments.sh`
- [ ] Least privilege: vending identity set up with `delegate-resource-group-vending.sh`, resource groups created by `resource-groups.yml`, deploy identity Contributor on those groups only, plan identity Terraform Plan Reader (`sc-azure-iac-<env>-plan`)
- [ ] `acc`/`prd`: resource groups locked by the owner with `scripts/setup/lock-resource-groups.ps1` after the first apply
- [ ] GitHub: environments `<env>-plan` and `<env>` (reviewers, `main` only), 6 variables, `TF_VARS_JSON`
- [ ] Azure DevOps: service connection, environment with approval, variable group, pipeline, a parallel job

## Clean up

Destroy the example with Terraform, using the same backend settings as the pipeline, then remove the
setup itself:

```bash
cd terraform/examples/integration_platform
terraform init -backend-config="resource_group_name=$STATE_RG" -backend-config="storage_account_name=$STATE_SA" \
  -backend-config="container_name=tfstate" -backend-config="key=integration_platform-dev.tfstate" \
  -backend-config="use_azuread_auth=true"
ARM_SUBSCRIPTION_ID="$SUBSCRIPTION_ID" terraform destroy -var-file=environments/dev.tfvars

az ad app delete --id "$APP_ID"            # also removes its federated credentials
az group delete -n "$STATE_RG" --yes       # only when no state is needed any more
```
