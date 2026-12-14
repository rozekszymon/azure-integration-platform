// Module wrapper around naming.bicep for callers that prefer a module over imported functions.
// Deploys nothing; returns the names as outputs.
targetScope = 'subscription'

import { sharedNames, workloadNames, applicationNames, SharedNames, WorkloadNames, ApplicationNames } from 'naming.bicep'

@description('Workload (product) name, e.g. "orders".')
@minLength(2)
@maxLength(10)
param workload string

@description('Environment id, e.g. dev, tst, acc, prd.')
@minLength(1)
@maxLength(4)
param environment string

@description('Optional application within the workload, e.g. "publisher". Empty returns no application names.')
@maxLength(12)
param application string = ''

@description('Name of the shared platform layer.')
param sharedName string = 'shared'

@description('Optional short region code, e.g. weu.')
param locationShort string = ''

@description('Optional suffix for globally unique names, e.g. "01".')
param suffix string = ''

output shared SharedNames = sharedNames(sharedName, environment, locationShort, suffix)
output workload WorkloadNames = workloadNames(workload, environment, locationShort)
output application ApplicationNames? = empty(application) ? null : applicationNames(workload, application, environment, locationShort, suffix)
