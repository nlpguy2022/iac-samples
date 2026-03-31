targetScope = 'subscription'

@maxLength(15)
@description('Required. Unique identifier for the deployment. Will appear in resource names. Must be 15 characters or less.')
param project string

@maxLength(3)
@description('Optional. The instance number for the deployment. Must be 3 characters or less.')
param instanceNumber string = '001'

// @description('Optional. The core Resource Group name.')
// param resourceGroupNameCore string = 'rg-${project}-core'

@description('Optional. The default location for all resources.')
@allowed(['malaysiawest','southeastasia'])
param location string = 'malaysiawest'

@description('Optional. The location for AI resources.')
@allowed(['eastus','eastus2','australiaeast','japaneast'])
param aiLocation string = 'eastus2'

@description('Required. The environment type for the deployment.')
@allowed(['sbx','dev','test','prod'])
param environmentType string

@description('Azure region to location code mapping')
var locationMapping = {
  eastus: 'eus'
  eastus2: 'eus2'
  westeurope: 'weu'
  malaysiawest: 'myw'
  southeastasia: 'sea'
  australiaeast: 'aue'
}

@description('Get the short code for the region')
var locationCode = locationMapping[location]

@description('Generate the identifier suffix for default resource names')
var identifierSuffix = '${environmentType}-${locationCode}'

@description('Optional. The Workload Resource Group name.')
var resourceGroupNameWorkload string = 'rg-${project}-${identifierSuffix}'

// @description('Required. The password for the virtual machine.')
// @secure()
// param virtualMachinePassword string

@description('Required. The database username.')
@secure()
param dbUsername string

@description('Required. The database password.')
@secure()
param dbPassword string

@description('Required. The database user secret name.')
@secure()
param dbUserSecretName string

@description('Required. The database password secret name.')
@secure()
param dbPasswordSecretName string

// Core Resource Group

// module coreResourceGroup 'childModules/core.bicep' = {
//   name: '${uniqueString(deployment().name)}-core'
//   params: {
//     resourceGroupNameCore: resourceGroupNameCore
//     project: project
//     location: location
//   }
// }

// Workload Resource Group

module workloadResourceGroup 'childModules/workload.bicep' = {
  name: '${uniqueString(deployment().name)}-workload'
  params: {
    resourceGroupNameWorkload: resourceGroupNameWorkload
    // privateDnsZoneKeyVaultResourceId: coreResourceGroup.outputs.privateDnsZoneKeyVaultResourceId
    // subnetResourceId: coreResourceGroup.outputs.workloadSubnetResourceId
    // logAnalyticsWorkspaceResourceId: coreResourceGroup.outputs.logAnalyticsWorkspaceResourceId
    // virtualMachinePassword: virtualMachinePassword
    project: project
    environment: environmentType
    instanceNumber: instanceNumber
    defaultLocation: location
    aiLocation: aiLocation
    dbUsername: dbUsername
    dbPassword: dbPassword
    dbUserSecretName:dbUserSecretName
    dbPasswordSecretName:dbPasswordSecretName

  }
}
