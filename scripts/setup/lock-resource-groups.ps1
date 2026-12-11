<#
.SYNOPSIS
  PowerShell version of lock-resource-groups.sh: a CanNotDelete lock on the resource groups of a
  production-like environment (acc, prd), set by the subscription owner, not by the pipeline.
  Creating or deleting locks needs Microsoft.Authorization/locks/* (Owner or User Access Administrator), which
  the pipeline identity deliberately does not have. While the lock is set nothing in the group can be deleted,
  including role assignments: remove the lock (-Remove), apply, lock again.
  https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/lock-resources#who-can-create-or-delete-locks

.EXAMPLE
  ./scripts/setup/lock-resource-groups.ps1 -ExpectedTenantId <tenant id> -ResourceGroup rg-orders-prd-weu, rg-integration-prd-weu
.EXAMPLE
  ./scripts/setup/lock-resource-groups.ps1 -ExpectedTenantId <tenant id> -ResourceGroup rg-orders-prd-weu -Remove
#>
param(
  [Parameter(Mandatory)] [string] $ExpectedTenantId,
  [Parameter(Mandatory)] [string[]] $ResourceGroup,
  [switch] $Remove
)
$ErrorActionPreference = 'Stop'
$lockName = 'owner-cannotdelete'
$tenant = az account show --query tenantId -o tsv
if ($tenant -ne $ExpectedTenantId) { throw 'Signed in to another tenant: run az login for the right one.' }
Write-Host "Subscription: $(az account show --query name -o tsv)"

foreach ($rg in $ResourceGroup) {
  if ($Remove) {
    az lock delete --name $lockName --resource-group $rg -o none
    if ($LASTEXITCODE -ne 0) { throw "Could not remove the lock from $rg." }
    Write-Host "Removed $lockName from $rg."
  } else {
    az lock create --name $lockName --resource-group $rg --lock-type CanNotDelete `
      --notes 'Set by the subscription owner. Remove with scripts/setup/lock-resource-groups.ps1 -Remove.' -o none
    if ($LASTEXITCODE -ne 0) { throw "Could not lock $rg." }
    Write-Host "Locked $rg (CanNotDelete)."
  }
}
