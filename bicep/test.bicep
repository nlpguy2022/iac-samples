targetScope = 'resourceGroup'

@description('The project name')
param project string = 'XXX'

@description('The location for AI Services (e.g., OpenAI, Azure Document Intelligence, etc.)')
@allowed(['eastus','eastus2','australiaeast','japaneast'])
param aiLocation string = 'eastus2'

@description('Required. The environment type for the deployment.')
@allowed(['sbx','dev','test','prod'])
param environment string = 'sbx'

@description('Azure region to location code mapping')
var locationMapping = {
  eastus: 'eus'
  eastus2: 'eus2'
  malaysiawest: 'myw'
  southeastasia: 'sea'
  australiaeast: 'aue'
  japaneast: 'jpe'
}
var aiLocationShort = locationMapping[aiLocation]

@maxLength(3)
@description('Optional. The instance number for the deployment. Must be 3 characters or less.')
param instanceNumber string = '001'

var aiName = '${project}-${environment}-${aiLocationShort}-${instanceNumber}'

@description('Name of the AI Foundry instance')
var foundryName = 'aif-${aiName}'
param foundrySKU string = 'S0' //Standard SKU
param cognitiveRestore bool = false //set to true to restore from a deleted account

var tags = {
  ENVIRONMENT: environment
  PROJECT: project
  OWNER: 'XXX'
}

// AI Services (Foundry)
module aiFoundry 'br/public:avm/res/cognitive-services/account:0.9.0' = {
  
  name: 'aiFoundry-deployment'
  params: {
    name: foundryName
    location: aiLocation
    kind: 'AIServices'
    sku: foundrySKU
    customSubDomainName: foundryName
    networkAcls: {
      defaultAction: 'Allow'
    }
    publicNetworkAccess: 'Enabled'
    restore: cognitiveRestore
    managedIdentities: {
      systemAssigned: true
    }
    // deployments: aiModelDeployments //enable this if you have quota and want to directly provision your models in the IaC
    tags: tags
  }
}

// Outputs
output aiFoundryName string = aiFoundry.outputs.name
output aiFoundryResourceId string = aiFoundry.outputs.resourceId
