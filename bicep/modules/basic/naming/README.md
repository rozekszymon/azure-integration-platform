# naming (Bicep)

Naming functions for the three layers of an integration platform. Deploys nothing. Same inputs give
exactly the same names as the Terraform module [`terraform/modules/basic/naming`](../../../../terraform/modules/basic/naming/README.md),
so the resource group vending pipeline, Terraform deployments and Bicep deployments always agree on names.
`scripts/check-naming-parity.sh` proves it for a set of inputs (part of `scripts/validate.sh`).

| Layer | Function | Example (`orders`, `publisher`, `dev`, `weu`) |
| --- | --- | --- |
| shared | `sharedNames(sharedName, environment, locationShort, suffix)` | `rg-shared-dev-weu`, `sbns-shared-dev-weu-01` |
| workload | `workloadNames(workload, environment, locationShort)` | `rg-orders-dev-weu`, `asp-orders-dev-weu` |
| application | `applicationNames(workload, application, environment, locationShort, suffix)` | `rg-orders-publisher-dev-weu`, `kvorderspublisherdevweu` |

Key Vault and storage account names drop dashes and are cut at 24 characters.

## Usage

Import the functions (Bicep 0.30 or later):

```bicep
import { applicationNames } from '../../modules/basic/naming/naming.bicep'

var names = applicationNames('orders', 'publisher', environment, 'weu', '')

resource kv 'Microsoft.KeyVault/vaults@2024-11-01' existing = {
  name: names.keyVault
}
```

Or use `main.bicep` as a module when you only need outputs:

```bicep
module names '../../modules/basic/naming/main.bicep' = {
  name: 'names'
  params: {
    workload: 'orders'
    application: 'publisher'
    environment: 'dev'
    locationShort: 'weu'
  }
}
```

## Why one naming standard

Resource groups are created by a separate vending pipeline (see `docs/security/pipeline-identities.md`).
The deployment pipeline cannot create them, so it must compute the same names to find them. One set of
functions, mirrored in Terraform and Bicep and checked for parity, removes that drift.
Microsoft guidance: [Define your naming convention](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming),
[Bicep user-defined functions](https://learn.microsoft.com/azure/azure-resource-manager/bicep/user-defined-functions),
[Bicep import](https://learn.microsoft.com/azure/azure-resource-manager/bicep/bicep-import).
