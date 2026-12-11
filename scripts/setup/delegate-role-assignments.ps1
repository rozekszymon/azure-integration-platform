<#
.SYNOPSIS
  PowerShell version of delegate-role-assignments.sh (Windows, no bash or jq needed).

  Gives a pipeline identity "Role Based Access Control Administrator" with the Microsoft condition
  "Constrain roles and principal types", built from the role catalogue
  (terraform/modules/basic/role_catalogue/roles.json): add and remove role assignments only for the catalogue
  roles, only for Group or ServicePrincipal, never for the identity itself except the roles marked
  self_assignable in the catalogue (Key Vault Secrets Officer). Creates the assignment or replaces its condition, then fails if
  any role without a condition (built-in or custom) still lets the identity assign roles.
  https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-principal-types

.EXAMPLE
  ./scripts/setup/delegate-role-assignments.ps1 -SpObjectId <object id> -Scope /subscriptions/<id> -ExpectedTenantId <tenant id> -DryRun
#>
param(
  [Parameter(Mandatory)] [string] $SpObjectId,
  [Parameter(Mandatory)] [string] $Scope,
  [Parameter(Mandatory)] [string] $ExpectedTenantId,
  [switch] $DryRun
)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '../..')

$rbacAdmin = 'f58310d9-a9f6-439a-9e8d-f62e7b41a168' # Role Based Access Control Administrator
$tenant = az account show --query tenantId -o tsv
if ($tenant -ne $ExpectedTenantId) { throw 'Signed in to another tenant: run az login for the right one.' }

$catalogue = Get-Content terraform/modules/basic/role_catalogue/roles.json -Raw | ConvertFrom-Json
$ids = foreach ($role in $catalogue.roles.PSObject.Properties) {
  # The GUIDs in the catalogue must match Azure's built-in roles (a typo would allow the wrong role).
  $actual = az role definition list --name $role.Name --query '[0].name' -o tsv
  if ($actual -ne $role.Value.id) { throw "Role '$($role.Name)' has id '$actual' in Azure, '$($role.Value.id)' in roles.json." }
  $role.Value.id
}
$roles = $ids -join ', '
$selfIds = @($catalogue.roles.PSObject.Properties | Where-Object { $_.Value.self_assignable } | ForEach-Object { $_.Value.id }) -join ', '
function Get-NotSelf([string] $Source) {
  # PrincipalId is a request attribute on write and a resource attribute on delete.
  $notSelf = "@$Source[Microsoft.Authorization/roleAssignments:PrincipalId] ForAnyOfAllValues:GuidNotEquals {$SpObjectId}"
  if ($selfIds) { return "($notSelf OR @$Source[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$selfIds})" }
  return $notSelf
}
$types = ($catalogue.principal_types | ForEach-Object { "'$_'" }) -join ', '
$condition = "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR (@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @Request[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {$types} AND $(Get-NotSelf 'Request'))) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR (@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @Resource[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {$types} AND $(Get-NotSelf 'Resource')))"
$description = "Pipeline: assign and remove only the $($ids.Count) catalogue roles, for groups and service principals, not for itself"

Write-Host "Condition ($($ids.Count) roles, principal types $types):"
Write-Host $condition
if ($DryRun) { return }

$existing = az role assignment list --assignee $SpObjectId --scope $Scope --role $rbacAdmin --query "[?scope=='$Scope'] | [0]" -o json | ConvertFrom-Json
if ($null -eq $existing) {
  az role assignment create --assignee-object-id $SpObjectId --assignee-principal-type ServicePrincipal `
    --role $rbacAdmin --scope $Scope --description $description `
    --condition $condition --condition-version 2.0 -o none
  Write-Host 'Created the conditional Role Based Access Control Administrator assignment.'
} else {
  $existing.condition = $condition
  $existing.conditionVersion = '2.0'
  $existing.description = $description
  $file = Join-Path ([IO.Path]::GetTempPath()) 'rbac-admin.json'
  $existing | ConvertTo-Json -Depth 5 | Set-Content $file -Encoding utf8
  az role assignment update --role-assignment "@$file" -o none
  Write-Host 'Updated the condition of the existing Role Based Access Control Administrator assignment.'
}

# The identity must not hold, without a condition, any role (built-in or custom) whose actions allow assigning
# roles, editing role definitions or elevating access.
$targets = 'microsoft.authorization/roleassignments/write', 'microsoft.authorization/roledefinitions/write',
  'microsoft.authorization/elevateaccess/action'
function Test-ActionPattern([string] $Pattern, [string] $Action) {
  $regex = '^' + [regex]::Escape($Pattern.ToLowerInvariant()).Replace('\*', '.*') + '$'
  return $Action -match $regex
}
$assignments = az role assignment list --assignee $SpObjectId --all --include-inherited -o json | ConvertFrom-Json
$risky = foreach ($assignment in $assignments | Where-Object { $null -eq $_.condition }) {
  $permissions = az role definition list --name ($assignment.roleDefinitionId -split '/')[-1] --query '[0].permissions' -o json | ConvertFrom-Json
  $grants = foreach ($permission in $permissions) {
    foreach ($target in $targets) {
      $allowed = @($permission.actions | Where-Object { Test-ActionPattern $_ $target }).Count -gt 0
      $excluded = @($permission.notActions | Where-Object { Test-ActionPattern $_ $target }).Count -gt 0
      if ($allowed -and -not $excluded) { $target }
    }
  }
  if ($grants) { "$($assignment.roleDefinitionName)`t$($assignment.scope)`t$(($grants | Select-Object -Unique) -join ', ')" }
}
if ($risky) {
  Write-Warning "The identity can still assign roles without the condition through:`n$($risky -join "`n")"
  exit 2
}
Write-Host 'Check passed: no role without a condition lets this identity assign roles, edit role definitions or elevate access.'
