# Sample AVM Bicep Test Deployment

- Last deployed: 04 November 2025
- Deployed by: nlpguy2022
- Status: Successful

## 🧱 Infrastructure as Code with Azure Verified Modules (AVMs)

### Overview

Our Infrastructure as Code (IaC) approach is based on **Azure Verified Modules (AVMs)** — Microsoft-authored, enterprise-grade building blocks for deploying and managing Azure resources consistently, securely, and at scale.

We use AVMs to ensure that all our Azure infrastructure deployments adhere to:

- Our **internal security and compliance policies**
- **Azure Well-Architected Framework** principles
- **Consistent, reusable patterns** across environments and teams

---

### 🚀 What Are Azure Verified Modules (AVMs)?

**Azure Verified Modules (AVMs)** are prebuilt, open-source Infrastructure as Code (IaC) modules published by Microsoft.  
They follow strict guidelines for:

- **Security and compliance**
- **Consistency and maintainability**
- **Test coverage and documentation**

AVMs are available for both:

- **Bicep** modules (`.bicep`)
- **Terraform** modules (`.tf`)

These modules cover most core Azure services (e.g., Networking, Compute, Storage, Databases, Monitoring).

---

### 🧩 Our IaC Design Principles

We follow a modular and layered IaC design using AVMs:

| Layer                 | Description                                                           |
| --------------------- | --------------------------------------------------------------------- |
| **Foundation Layer**  | Core shared resources like networking, Key Vaults, and identity.      |
| **Platform Layer**    | Shared services such as monitoring, logging, and security controls.   |
| **Application Layer** | Application-specific infrastructure built on top of verified modules. |

Each layer consumes Azure Verified Modules to ensure compliance and consistency.

---

### 🛠️ Implementation Approach

#### 1. **Module Sourcing**

All AVMs are sourced from the official **Azure Verified Modules registry**:

- **Bicep Registry:** `br:mcr.microsoft.com/bicep/avm/...`
- **Terraform Registry:** `Azure/avm-*/<module>` (on [registry.terraform.io](https://registry.terraform.io))

We reference these modules directly, or fork them into our private GitHub Enterprise organization if customization is required.

---

#### 2. **Configuration & Composition**

Each deployment uses AVMs as building blocks.  
Example (Bicep):

```bicep
module vnet 'br:mcr.microsoft.com/bicep/avm/res/network/virtualnetwork:1.0.0' = {
  name: 'vnet-hub'
  params: {
    name: 'hub-vnet'
    addressSpace: ['10.0.0.0/16']
    location: resourceGroup().location
    tags: { environment: 'prod' }
  }
}
```

#### 3. **Getting Started**

For Azure CLI:

```cmd
// login
az login

// get subscription id
az account show

// set subscription id
az account set --subscription <subscription-id>

// Deploy your resources
az deployment sub create-name <deployment-name> --location <region> --template-file <file.bicep> --parameters <parameters.json>

// Show deployments in subscription
az deployment sub list --output table

// Show deployments in resource group
az deployment list --resource-group <rg-name> --output table

// Cancel deployments (if any issues)
az deployment group cancel --resource-group <rg-name> --name <deployment-name>

//Delete resource group
az group delete --name <rg-name> --yes --no-wait

// Delete resources with soft delete enabled (e.g., Log Analytics) - exception is Key Vault
az monitor log-analytics workspace delete --resource-group <rg-name> --workspace-name <ws-name> --force true --yes
// Verify resource deleted
az monitor log-analytics workspace list-deleted-workspaces --output table

// Show all resource groups
az group list --output table

// Verify if resource group exists
az group exists --name <rg-name>

// Delete existing deployment
az deployment sub delete --name <deployment-name>

// Verify existing deployments
az deployment sub list --output table
```

For Azure Powershell:

```cmd
// Activate powershell
pwsh

// If needed, download the Az module for Azure Powershell
Install-Module -Name Az -Repository PSGallery -Force
Update-Module -Name Az -Force

// Connect to your Azure Account
Connect-AzAccount

// If you dont have bicep, install bicep
brew tap azure/bicep
brew install bicep
// For Windows users, use the Azure CLI to download bicep
// az bicep install

// Deploy the resources
// Modify the naming and specifications in the main.parameters.json file
// Add -WhatIf if you want to plan out the deployment and check for errors
// Add -Verbose to see the deployment responses
New-AzDeployment -Location 'southeastasia' -deploymentname 'projecttestdeployment1' -TemplateFile 'main.bicep' -TemplateParameterFile 'main.parameters.json'

// Remove the deployed resources
Remove-AzResourceGroup -Name "rg-<name>" -Force
```
