// Naming functions (no resources): one place that decides the names for the three layers of an
// integration platform. Same inputs give the same names as terraform/modules/basic/naming, so the
// resource group vending pipeline and every deployment (Terraform or Bicep) agree on every name.
//
//   shared      : platform resources used by all workloads (Service Bus, API Management, monitoring)
//   workload    : resources shared by the applications of one workload (resource group, App Service plan)
//   application : one deployable app (resource group, Function App, storage, Key Vault, App Insights, identity)
//
// Usage:
//   import { sharedNames, workloadNames, applicationNames } from '../../modules/basic/naming/naming.bicep'
//   var names = applicationNames('orders', 'publisher', 'dev', 'weu', '')

@export()
@description('Names of the shared platform layer.')
type SharedNames = {
  resourceGroup: string
  logAnalyticsWorkspace: string
  serviceBusNamespace: string
  apiManagement: string
  virtualNetwork: string
}

@export()
@description('Names of one workload.')
type WorkloadNames = {
  resourceGroup: string
  appServicePlan: string
}

@export()
@description('Names of one application within a workload.')
type ApplicationNames = {
  resourceGroup: string
  functionApp: string
  applicationInsights: string
  userAssignedIdentity: string
  keyVault: string
  storageAccount: string
}

func region(locationShort string) string => empty(locationShort) ? '' : '-${locationShort}'

func sfx(suffix string) string => empty(suffix) ? '' : '-${suffix}'

func cap24(value string) string => length(value) > 24 ? substring(value, 0, 24) : value

@export()
@description('Shared layer names, e.g. rg-shared-dev-weu, sbns-shared-dev-weu-01.')
func sharedNames(sharedName string, environment string, locationShort string, suffix string) SharedNames => {
  resourceGroup: 'rg-${sharedName}-${environment}${region(locationShort)}'
  logAnalyticsWorkspace: 'log-${sharedName}-${environment}${region(locationShort)}'
  serviceBusNamespace: 'sbns-${sharedName}-${environment}${region(locationShort)}${sfx(suffix)}'
  apiManagement: 'apim-${sharedName}-${environment}${region(locationShort)}${sfx(suffix)}'
  virtualNetwork: 'vnet-${sharedName}-${environment}${region(locationShort)}'
}

@export()
@description('Workload names, e.g. rg-orders-dev-weu, asp-orders-dev-weu.')
func workloadNames(workload string, environment string, locationShort string) WorkloadNames => {
  resourceGroup: 'rg-${workload}-${environment}${region(locationShort)}'
  appServicePlan: 'asp-${workload}-${environment}${region(locationShort)}'
}

@export()
@description('Application names, e.g. rg-orders-publisher-dev-weu, kvorderspublisherdevweu (max 24 characters).')
func applicationNames(workload string, application string, environment string, locationShort string, suffix string) ApplicationNames => {
  resourceGroup: 'rg-${workload}-${application}-${environment}${region(locationShort)}'
  functionApp: 'func-${workload}-${application}-${environment}${region(locationShort)}${sfx(suffix)}'
  applicationInsights: 'appi-${workload}-${application}-${environment}${region(locationShort)}'
  userAssignedIdentity: 'id-${workload}-${application}-${environment}${region(locationShort)}'
  keyVault: cap24(replace('kv${workload}${application}${environment}${locationShort}${suffix}', '-', ''))
  storageAccount: cap24(replace('st${workload}${application}${environment}${locationShort}${suffix}', '-', ''))
}
