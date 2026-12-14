<#
.SYNOPSIS
  Assigns the built-in Azure Policy definitions of the security-first standard (security-policies.json) to a
  subscription or resource group, first with effect Audit, later Deny.

.DESCRIPTION
  Terraform defaults and tests keep our own code secure; Azure Policy keeps everything else (portal clicks, other
  tools, old resources) in line. Run with -Effect Audit, check Policy > Compliance, fix what is red, then run again
  with -Effect Deny. Needs Owner or Resource Policy Contributor on the scope.

.EXAMPLE
  ./scripts/setup/assign-security-policies.ps1 -ExpectedTenantId $tenantId -Scope "/subscriptions/$subscriptionId" -Effect Audit
  ./scripts/setup/assign-security-policies.ps1 -ExpectedTenantId $tenantId -Scope "/subscriptions/$subscriptionId" -Effect Deny
  ./scripts/setup/assign-security-policies.ps1 ... -Remove   # removes the assignments again (after a test)

.LINK
  https://learn.microsoft.com/azure/governance/policy/assign-policy-azurecli
#>
param(
  [Parameter(Mandatory)] [string] $ExpectedTenantId,
  [Parameter(Mandatory)] [string] $Scope,
  [ValidateSet('Audit', 'Deny')] [string] $Effect = 'Audit',
  [switch] $Remove,
  [switch] $DryRun
)
$ErrorActionPreference = 'Stop'

$tenant = az account show --query tenantId -o tsv
if ($tenant -ne $ExpectedTenantId) { throw "Signed in to another tenant: run az login for the right one." }

$config = Get-Content (Join-Path $PSScriptRoot 'security-policies.json') -Raw | ConvertFrom-Json
$index = 0
foreach ($p in $config.policies) {
  $index++
  $name = 'sec-first-{0:d2}' -f $index
  if ($Remove) {
    if (-not $DryRun) { az policy assignment delete --name $name --scope $Scope -o none 2>$null }
    Write-Host "Removed $name ($($p.displayName))"
    continue
  }
  $definition = az policy definition list --query "[?displayName=='$($p.displayName)'] | [0]" -o json | ConvertFrom-Json
  if (-not $definition) { throw "Built-in policy not found: '$($p.displayName)'. Check the name in the portal (Policy > Definitions)." }

  # Use the requested effect when the definition allows it, otherwise keep its default (e.g. AuditIfNotExists).
  $allowed = $definition.parameters.effect.allowedValues
  $params = @{}
  if ($allowed -and ($allowed -contains $Effect)) { $params.effect = @{ value = $Effect } }
  $paramsJson = ($params | ConvertTo-Json -Compress -Depth 5)

  Write-Host "$name  $($p.displayName)  effect=$(if ($params.effect) { $Effect } else { 'default' })  ($($p.why))"
  if ($DryRun) { continue }
  $file = New-TemporaryFile
  Set-Content -Path $file -Value $paramsJson
  az policy assignment create --name $name --display-name "Security first: $($p.displayName)" `
    --policy $definition.name --scope $Scope --params "@$file" -o none
  Remove-Item $file
}
