<#
.SYNOPSIS
  PowerShell version of delegate-resource-group-vending.sh (Windows, no bash or jq needed).

  Sets up the identity of the resource group vending pipeline (terraform/platform/resource_groups) with the least it
  needs on the subscription: the custom role "Resource Group Vendor" (read and create resource groups, set locks,
  no resourceGroups/delete) and "Role Based Access Control Administrator" with a condition: assign and remove only the
  vending roles of the role catalogue (Contributor, Reader), only to Group or ServicePrincipal, only to the
  principals in -AllowedPrincipalIds, never to itself. It also gets "Storage Blob Data Contributor" on the state
  container (-StateScope), where the pipeline keeps its own state. Run it again when a developer group or identity is added.
  https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-specific-groups-or-users

.EXAMPLE
  ./scripts/setup/delegate-resource-group-vending.ps1 -SpObjectId <vending sp> -Scope /subscriptions/<id> `
    -ExpectedTenantId <tenant id> -AllowedPrincipalIds <deployment sp>,<plan sp>,<developer group> `
    -StateScope <storage account id>/blobServices/default/containers/tfstate -DryRun
#>
param(
  [Parameter(Mandatory)] [string] $SpObjectId,
  [Parameter(Mandatory)] [string] $Scope,
  [Parameter(Mandatory)] [string] $ExpectedTenantId,
  [Parameter(Mandatory)] [string[]] $AllowedPrincipalIds,
  [Parameter(Mandatory)] [string] $StateScope,
  [switch] $DryRun
)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '../..')

$rbacAdmin = 'f58310d9-a9f6-439a-9e8d-f62e7b41a168' # Role Based Access Control Administrator
$roleName = 'Resource Group Vendor'
$stateRole = 'Storage Blob Data Contributor'
$tenant = az account show --query tenantId -o tsv
if ($tenant -ne $ExpectedTenantId) { throw 'Signed in to another tenant: run az login for the right one.' }
if ($AllowedPrincipalIds -contains $SpObjectId) { throw 'AllowedPrincipalIds must not contain the vending identity itself.' }

# Creates or updates a custom role at $Scope from a definition in the create format and returns its id.
# update expects the full definition as az role definition list returns it (roleName, permissions...),
# not the create format: start from the existing role and overwrite its fields.
function Set-CustomRole([string] $Name, $Definition) {
  $file = Join-Path ([IO.Path]::GetTempPath()) 'custom-role.json'
  $existingRole = az role definition list --custom-role-only true --name $Name --scope $Scope --query '[0].name' -o tsv
  if (-not $existingRole) {
    $Definition | ConvertTo-Json -Depth 4 | Set-Content $file -Encoding utf8
    az role definition create --role-definition "@$file" -o none
    if ($LASTEXITCODE -ne 0) { throw "Could not create the custom role $Name." }
    Write-Host "Created the custom role $Name."
  } else {
    $current = az role definition list --custom-role-only true --name $Name --scope $Scope --query '[0]' -o json | ConvertFrom-Json
    $current.roleName = $Name
    $current.description = $Definition.Description
    $current.assignableScopes = @($Scope)
    $current.permissions = @([ordered]@{
      actions = $Definition.Actions; notActions = @(); dataActions = @(); notDataActions = @()
    })
    $current | ConvertTo-Json -Depth 6 | Set-Content $file -Encoding utf8
    az role definition update --role-definition "@$file" -o none
    if ($LASTEXITCODE -ne 0) { throw "Could not update the custom role $Name." }
    Write-Host "Updated the custom role $Name."
  }
  foreach ($attempt in 1..6) { # a new role definition takes a moment to show up
    $id = az role definition list --custom-role-only true --name $Name --scope $Scope --query '[0].name' -o tsv
    if ($id) { return $id }
    Start-Sleep -Seconds 10
  }
  throw "Could not read the id of the custom role $Name."
}

# Built-in vending roles must have the id in the catalogue; custom ones are created here first.
$catalogue = Get-Content terraform/modules/basic/role_catalogue/roles.json -Raw | ConvertFrom-Json
$ids = foreach ($role in $catalogue.vending_roles.PSObject.Properties) {
  if ($role.Value.custom) {
    $customDefinition = [ordered]@{
      Name = $role.Name; Description = $role.Value.used_for; Actions = @($role.Value.actions)
      NotActions = @(); DataActions = @(); NotDataActions = @(); AssignableScopes = @($Scope)
    }
    if ($DryRun) {
      Write-Host "Custom vending role $($role.Name):"; $customDefinition | ConvertTo-Json -Depth 4 | Write-Host
      "<id of $($role.Name)>"
    } else {
      Set-CustomRole $role.Name $customDefinition
    }
  } else {
    $actual = az role definition list --name $role.Name --query '[0].name' -o tsv
    if ($actual -ne $role.Value.id) { throw "Role '$($role.Name)' has id '$actual' in Azure, '$($role.Value.id)' in roles.json." }
    $role.Value.id
  }
}
$roles = $ids -join ', '
$principals = $AllowedPrincipalIds -join ', '
function Get-Check([string] $Source) {
  "@$Source[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {$roles} AND @$Source[Microsoft.Authorization/roleAssignments:PrincipalType] ForAnyOfAnyValues:StringEqualsIgnoreCase {'Group', 'ServicePrincipal'} AND @$Source[Microsoft.Authorization/roleAssignments:PrincipalId] ForAnyOfAnyValues:GuidEquals {$principals}"
}
$condition = "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR ($(Get-Check 'Request'))) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR ($(Get-Check 'Resource')))"
$description = "Resource group vending: assign and remove only $($ids.Count) vending roles, only for the listed identities and groups"

$definition = [ordered]@{
  Name             = $roleName
  Description      = 'Create resource groups and set locks. Cannot delete resource groups or change anything inside them.'
  Actions          = @(
    'Microsoft.Resources/subscriptions/read',
    'Microsoft.Resources/subscriptions/resourceGroups/read',
    'Microsoft.Resources/subscriptions/resourceGroups/write',
    'Microsoft.Authorization/locks/read',
    'Microsoft.Authorization/locks/write',
    'Microsoft.Authorization/locks/delete',
    'Microsoft.Authorization/roleAssignments/read'
  )
  NotActions       = @(); DataActions = @(); NotDataActions = @()
  AssignableScopes = @($Scope)
}
Write-Host "Custom role ${roleName}:"; $definition | ConvertTo-Json -Depth 4 | Write-Host
Write-Host "Condition ($($ids.Count) roles, principals $principals):"; Write-Host $condition
if ($DryRun) { return }

$null = Set-CustomRole $roleName $definition
foreach ($attempt in 1..6) { # a new custom role takes a moment to become assignable
  az role assignment create --assignee-object-id $SpObjectId --assignee-principal-type ServicePrincipal `
    --role $roleName --scope $Scope -o none 2>$null
  if ($LASTEXITCODE -eq 0) { break }
  if ($attempt -eq 6) { throw "Could not assign $roleName." }
  Start-Sleep -Seconds 10
}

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

# The pipeline's own state: data access on the state container only, nothing on the account.
az role assignment create --assignee-object-id $SpObjectId --assignee-principal-type ServicePrincipal `
  --role $stateRole --scope $StateScope -o none
if ($LASTEXITCODE -ne 0) { throw "Could not assign $stateRole on the state container." }
Write-Host "Assigned $stateRole on the state container."

# Nothing else may let the vending identity assign roles or delete resource groups.
$unconditioned = az role assignment list --assignee $SpObjectId --all --include-inherited `
  --query "[?condition==null && roleDefinitionName!='$roleName' && !(roleDefinitionName=='$stateRole' && scope=='$StateScope')].[roleDefinitionName, scope]" -o tsv
if ($unconditioned) {
  Write-Warning "The vending identity holds other roles without a condition; remove them:`n$unconditioned"
  exit 2
}
Write-Host "Check passed: the vending identity holds only $roleName, the conditioned RBAC Administrator and $stateRole on the state container."
