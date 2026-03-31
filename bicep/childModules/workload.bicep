targetScope = 'subscription'

@description('The Owner Tag')
param owner_tag string = 'XXX'

@description('The project name')
param project string = 'XXX'

@description('The default location for resources')
@allowed(['malaysiawest','southeastasia'])
param defaultLocation string = 'malaysiawest'

@description('TEMPORARY FIX: The location for Azure ML. Due to unavailability of Azure ML in Malaysia West, we default to Southeast Asia as fallback.')
param azureMLLocation string = 'southeastasia'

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
var defaultLocationShort = locationMapping[defaultLocation]
var aiLocationShort = locationMapping[aiLocation]
var amlLocationShort = locationMapping[azureMLLocation]

@maxLength(3)
@description('Optional. The instance number for the deployment. Must be 3 characters or less.')
param instanceNumber string = '001'

var aiName = '${project}-${environment}-${aiLocationShort}-${instanceNumber}'
var defaultName = '${project}-${environment}-${defaultLocationShort}-${instanceNumber}'

param resourceGroupNameWorkload string // inherit from main.bicep 'rg-${project}-${environment}-${defaultLocationShort}'

@description('Name of the ADF instance')
var adfName = 'adf-${defaultName}'

@description('Azure ML instance configuration. Storage account name must be between 3 and 24 characters in length and use numbers and lower-case letters only.')
// Require second instance for Azure ML storage account
var storageAccountName = 'st${project}${environment}${defaultLocationShort}${padLeft(string(int(instanceNumber) + 1),3,'0')}'
var applicationInsightsName = 'appi-${defaultName}'
var aml_monitoring_workspace_name = 'log${project}${environment}${defaultLocationShort}'
// var containerRegistryName = 'acr${project}${environment}${defaultLocationShort}' //not provisioned at the moment because no ML use case
var workspaceName = 'mlw-${project}-${environment}-${amlLocationShort}-${instanceNumber}'

@description('Name of the Backend Web App instance')
var webAppNameBE = 'app-be-${defaultName}'
var webAppNameFE = 'app-fe-${defaultName}'
param webAppSKU string = 'B1' //Basic Tier
param linuxFxVersionBE string = 'PYTHON|3.11' //for Linux App Backend
param linuxFxVersionFE string = 'NODE|20-lts' //for Linux App Frontend
var appServicePlanPortalName = 'asp-${defaultName}'
@allowed(['linux','windows','app','elastic','functionApp'])
param appServiceOS string = 'linux'
@allowed(['app', 'app,container,windows', 'app,linux', 'app,linux,container'])
param appServiceType string = 'app,linux'

@description('Name of the AI Foundry instance')
var foundryName = 'aif-${aiName}'
param foundrySKU string = 'S0' //Standard SKU
param cognitiveRestore bool = false //set to true to restore from a deleted account

// This is for importing models, but is disabled unless Microsoft has already given you deployment quota
// param modelAPIVersion string = '2025-08-07'
// import { deploymentType } from 'br/public:avm/res/cognitive-services/account:0.12.0'
// @description('Optional. Specifies the OpenAI deployments to create.')
// param aiModelDeployments deploymentType[] = [
//   {
//     name: 'gpt-5'
//     model: {
//       name: 'gpt-5'
//       version: modelAPIVersion  // latest stable API version
//       format: 'OpenAI'       // model provider
//     }
//     sku: {
//       name: 'GlobalStandard'
//       capacity: 1
//     }
//   }
//   {
//     name: 'gpt-5-mini'
//     model: {
//       name: 'gpt-5-mini'
//       version: modelAPIVersion
//       format: 'OpenAI'
//     }
//     sku: {
//       name: 'GlobalStandard'
//       capacity: 1
//     }
//   }
//   {
//     name: 'gpt-5-nano'
//     model: {
//       name: 'gpt-5-nano'
//       version: modelAPIVersion
//       format: 'OpenAI'
//     }
//     sku: {
//       name: 'GlobalStandard'
//       capacity: 1
//     }
//   }
// ]

@description('Name of the Key Vault instance')
var keyVaultName = 'kv-${project}${environment}${defaultLocationShort}'
param dbUserSecretName string
param dbUsername string
param dbPasswordSecretName string
@secure()
param dbPassword string

@description('Name of the SQL Server instance')
var sqlResourceName = 'sql-server-${defaultName}'
var sqlDBName = 'sql-db-${defaultName}'
@description('The SKU name for the SQL Database. E.g., S0, S1, P1, etc.')
param sqlSKUName string = 'P2' // 'S0'
@description('The SKU tier for the SQL Database. Can be Basic, Standard, or Premium.')
param sqlSKUTier string = 'Premium' // 'Standard'
@description('The maximum size of the SQL Database in bytes.')
param sqlMaxSizeBytes int = 805306368000 // 750 GB // 268435456000 // 250 GB
param allowAzureServices bool = true //boolean to enable azure resources to access db via network

@description('Specifies the name of the Azure Storage account. Must be between 3 and 24 characters in length and use numbers and lower-case letters only.')
var adlsName = 'st${project}${environment}${defaultLocationShort}${instanceNumber}'
@description('Specifies the name of the blob container.')
param adlsContainerName string = 'lnd' //this is the default container name for landing zone to ingest data in blob
param adlsSKU string = 'Standard_LRS' //Standard Tier, Local Redundant Storage since we are in Sandbox environment
param adlsType string = 'StorageV2' //General Purpose Storage v2
@allowed(['Hot','Cool'])
param adlsAccessTier string = 'Hot' //Hot access tier for frequent access

var tags = {
  ENVIRONMENT: environment
  PROJECT: project
  OWNER: owner_tag
}

var amlTags = {
  ENVIRONMENT: environment
  PROJECT: project
  SERVICE: 'AzureML'
  OWNER: owner_tag
}

// Resource Group
resource resourceGroup 'Microsoft.Resources/resourceGroups@2023-07-01' = {
  name: resourceGroupNameWorkload
  location: defaultLocation
  tags: tags
}

// Azure Data Factory
module dataFactory 'br/public:avm/res/data-factory/factory:0.8.0' = {
  scope: resourceGroup
  name: 'dataFactory-deployment'
  params: {
    name: adfName
    location: defaultLocation
    tags: tags
  }
}

// Azure ML Storage Account
module amlStorage 'br/public:avm/res/storage/storage-account:0.27.1' = {
  scope: resourceGroup
  params: {
    name: storageAccountName
    location: defaultLocation
    skuName: adlsSKU
    kind: adlsType
    allowCrossTenantReplication: false
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    allowSharedKeyAccess: true
    enableHierarchicalNamespace: false
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Allow'
    }
    supportsHttpsTrafficOnly: true
    accessTier: adlsAccessTier
    tags: amlTags
  }
}

// Log Analytics Workspace for Azure ML monitoring
module amlMonitoring 'br/public:avm/res/operational-insights/workspace:0.9.1' = {
  scope: resourceGroup
  name: 'amlMonitoring-deployment'
  params: {
    name: aml_monitoring_workspace_name
    location: defaultLocation
    skuName: 'PerGB2018'
    dataRetention: 90 //How long to retain logs in days
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
    forceCmkForQuery: false
    tags: amlTags
  }
}

// Application Insights for Azure ML
// Latest is 0.6.1 but pending BR update
module amlAppInsights 'br/public:avm/res/insights/component:0.5.0' = {
  scope: resourceGroup
  params: {
    name: applicationInsightsName
    location: defaultLocation
    kind: 'web'
    applicationType: 'web'
    workspaceResourceId: amlMonitoring.outputs.resourceId
    tags: amlTags
  }
}

// Container Registry for Azure ML
// Unused at the moment as no ML use case
// module amlRegistry 'br/public:avm/res/container-registry/registry:0.7.0' = {
//   scope: resourceGroup
//   name: 'amlRegistry-deployment'
//   params: {
//     name: containerRegistryName
//     location: defaultLocation
//     acrSku: 'Standard'
//     acrAdminUserEnabled: false
//   }
// }

// Key Vault
module keyVault 'br/public:avm/res/key-vault/vault:0.11.0' = {
  scope: resourceGroup
  name: 'keyVault-deployment'
  params: {
    name: keyVaultName
    location: defaultLocation
    sku: 'standard'
    enableSoftDelete: true
    enableRbacAuthorization: false
    accessPolicies: []
    secrets: [
      {
        name: dbUserSecretName
        value: dbUsername
      }
      {
        name: dbPasswordSecretName
        value: dbPassword
      }
    ]
    tags: tags
  }
}

// Azure ML Workspace
module amlWorkspace 'br/public:avm/res/machine-learning-services/workspace:0.13.0' = {
  scope: resourceGroup
  name: 'amlWorkspace-deployment'
  params: {
    name: workspaceName
    location: azureMLLocation
    sku: 'Basic'
    associatedStorageAccountResourceId: amlStorage.outputs.resourceId
    associatedKeyVaultResourceId: keyVault.outputs.resourceId
    associatedApplicationInsightsResourceId: amlAppInsights.outputs.resourceId
    // associatedContainerRegistryResourceId: amlRegistry.outputs.resourceId // Only if ACR instance will be deployed
    publicNetworkAccess: 'Enabled'
    hbiWorkspace: false
    systemDatastoresAuthMode: 'AccessKey'
    managedNetworkSettings: {
      isolationMode: 'Disabled'
    }
    tags: amlTags
  }
}

// App Service Plan
module appServicePlan 'br/public:avm/res/web/serverfarm:0.4.0' = {
  scope: resourceGroup
  name: 'appServicePlan-deployment'
  params: {
    name: appServicePlanPortalName
    location: defaultLocation
    skuName: webAppSKU
    kind: appServiceOS
    reserved: true
    tags: tags
    skuCapacity: 1 //disable autoscaling
  }
}

// Web App
module webAppBE 'br/public:avm/res/web/site:0.12.0' = {
  scope: resourceGroup
  name: 'webApp-be-deployment'
  params: {
    name: webAppNameBE
    location: defaultLocation
    kind: appServiceType // This must match with the OS type in App Service Plan
    serverFarmResourceId: appServicePlan.outputs.resourceId
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: linuxFxVersionBE
      minTlsVersion: '1.2'
      ftpsState: 'FtpsOnly'
    }
    managedIdentities: {
      systemAssigned: true
    }
    tags: tags
  }
}

module webAppFE 'br/public:avm/res/web/site:0.12.0' = {
  scope: resourceGroup
  name: 'webApp-fe-deployment'
  params: {
    name: webAppNameFE
    location: defaultLocation
    kind: appServiceType // This must match with the OS type in App Service Plan
    serverFarmResourceId: appServicePlan.outputs.resourceId
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: linuxFxVersionFE
      minTlsVersion: '1.2'
      ftpsState: 'FtpsOnly'
    }
    managedIdentities: {
      systemAssigned: true
    }
    tags: tags
  }
}

// AI Services (Foundry)
module aiFoundry 'br/public:avm/res/cognitive-services/account:0.9.0' = {
  scope: resourceGroup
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
    disableLocalAuth: false //set this to true if you want to enforce RBAC access to the resource (this means that EVERYONE who wants to use your foundry requires Cognitive Services OpenAI User or equivalent access)
    // deployments: aiModelDeployments //enable this if you have quota and want to directly provision your models in the IaC
    tags: tags
  }
}

// SQL Server
module sqlServer 'br/public:avm/res/sql/server:0.9.0' = {
  scope: resourceGroup
  name: 'sqlServer-deployment'
  params: {
    name: sqlResourceName
    location: defaultLocation
    administratorLogin: dbUsername
    administratorLoginPassword: dbPassword
    databases: [
      {
        name: sqlDBName
        skuName: sqlSKUName
        skuTier: sqlSKUTier
        maxSizeBytes: sqlMaxSizeBytes // 750 GB
        zoneRedundant: false
        readScale: 'Enabled'
        backupLongTermRetention: {
          weekOfYear: 1
        }
      }
    ]

    // if allowAzureServices is true, add a firewall rule to allow Azure services to access the SQL Server
    firewallRules: allowAzureServices ? [
      {
        name: 'AllowAzureServices'
        startIpAddress: '0.0.0.0'
        endIpAddress: '0.0.0.0'
      }
    ] : []
    tags: tags
  }
}

// ADLS Storage Account
module adlsStorage 'br/public:avm/res/storage/storage-account:0.17.1' = {
  scope: resourceGroup
  name: 'adlsStorage-deployment'
  params: {
    name: adlsName
    location: defaultLocation
    skuName: adlsSKU
    kind: adlsType
    accessTier: adlsAccessTier
    enableHierarchicalNamespace: true
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Allow'
    }
    blobServices: {
      containers: [
        {
          name: adlsContainerName
        }
      ]
    }
    tags: tags
  }
}

// Outputs
output dataFactoryName string = dataFactory.outputs.name
output dataFactoryResourceId string = dataFactory.outputs.resourceId
output amlWorkspaceName string = amlWorkspace.outputs.name
output amlWorkspaceResourceId string = amlWorkspace.outputs.resourceId
output webAppNameFE string = webAppFE.outputs.name
output webAppFEResourceId string = webAppFE.outputs.resourceId
output webAppNameBE string = webAppBE.outputs.name
output webAppBEResourceId string = webAppBE.outputs.resourceId
output aiFoundryName string = aiFoundry.outputs.name
output aiFoundryResourceId string = aiFoundry.outputs.resourceId
output keyVaultName string = keyVault.outputs.name
output keyVaultResourceId string = keyVault.outputs.resourceId
output sqlServerName string = sqlServer.outputs.name
output sqlServerResourceId string = sqlServer.outputs.resourceId
output adlsStorageName string = adlsStorage.outputs.name
output adlsStorageResourceId string = adlsStorage.outputs.resourceId
