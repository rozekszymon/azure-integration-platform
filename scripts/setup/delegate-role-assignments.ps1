<#
.SYNOPSIS
  PowerShell version of delegate-role-assignments.sh (Windows, no bash or jq needed).

  Gives a pipeline identity "Role Based Access Control Administrator" with the Microsoft condition
  "Constrain roles and principal types", built from the role catalogue
  (terraform/modules/basic/role_catalogue/roles.json): add and remove role assignments only for the catalogue
  roles, only for Group or ServicePrincipal. Creates the assignment or replaces its condition, then fails if
  the identity still holds Owner, User Access Administrator or an unconditioned RBAC Administrator.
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
$types = ($catalogue.principal_types | ForEach-Object { "'$_'" }) -join ', '
$condition = "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR (@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @Request[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {$types})) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR (@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @Resource[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {$types}))"
$description = "Pipeline: assign and remove only the $($ids.Count) roles of the role catalogue, for groups and service principals"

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

# The identity must not hold a role that can assign roles without this condition.
$risky = az role assignment list --assignee $SpObjectId --all --include-inherited `
  --query "[?roleDefinitionName=='Owner' || roleDefinitionName=='User Access Administrator' || (roleDefinitionName=='Role Based Access Control Administrator' && condition==null)].[roleDefinitionName, scope]" -o tsv
if ($risky) {
  Write-Warning "The identity can still assign any role through:`n$risky"
  exit 2
}
Write-Host 'Check passed: no Owner, User Access Administrator or unconditioned RBAC Administrator on this identity.'
