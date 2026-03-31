# Terraform Azure Data & AI Environment

This repository contains Terraform configuration to provision a reusable Azure **data & AI sandbox** (or higher environments) with a consistent naming convention and tagging model.

The solution is split into two logical stacks:

- An **index stack** under `terraform/index` that tracks the latest deployed instance number per project/environment.
- A **deploy stack** under `terraform/deploy` that actually creates the Azure resources for a given instance.

---

## High-Level Architecture

```mermaid
flowchart TD
    I[Index stack (terraform/index)] -->|outputs latest_instance| S[Remote state in Azure Storage\nrg-tfstate/st<project>tfstate/tfstate/index.tfstate]
    S -->|reads latest_instance| D[Deploy stack (terraform/deploy)]
    D --> RG[Resource Group]
    RG --> SQL[Azure SQL Server & DB]
    RG --> ST[ADLS Gen2 Storage Account]
    RG --> DBW[Azure Databricks Workspace]
    RG --> KV[Azure Key Vault]
    RG --> OAI[Azure OpenAI]
    RG --> DI[Azure Document Intelligence]
    RG --> ADF[Azure Data Factory]
    RG --> ASP[App Service Plan & Linux Web App]
    RG --> FUNC[Function App Plan & Linux Function App]
```

At a high level:

1. The **index stack** keeps a small Azure Resource Group with a tag representing the latest instance number.
2. Its state is stored in an Azure Storage Account (`st<project>tfstate`) and exposed via Terraform **remote state**.
3. The **deploy stack** reads this via Terraform remote state to know what the last deployed instance was and to compute the next one.

---

## Repository Layout

- `terraform/index/`
  - `main.tf`
  - `backend.tf`
  - `variables.tf`
  - `outputs.tf`
  - `terraform-instance-deploy.sh`
- `terraform/deploy/`
  - `main.tf`
  - `locals.tf`
  - `variables.tf`
  - `outputs.tf`
  - `sandbox.tfvars`, `terraform.auto.tfvars` (example variable files)
  - `terraform-deploy.sh`

---

## Index Stack (`terraform/index`)

### Purpose

The index stack is a tiny Terraform configuration whose job is to **persist the latest deployed instance number** for a given combination of:

- `project_name`
- `environment`
- `region`

This is useful when you want to deploy multiple isolated copies of the same environment (e.g. `001`, `002`, `003`) without manually tracking instance numbers.

### Key Files and Constructs

- `main.tf`
  - `provider "azurerm"` — configures the AzureRM provider.
  - `variable "project_name"` — project identifier (e.g. `<project>`).
  - `variable "environment"` — logical environment (e.g. `sandbox`, `dev`, `test`, `prod`).
  - `variable "region"` — Azure region to place the index resource group in.
  - `variable "latest_instance"` — number; current known latest instance (used to initialize or update the index).
  - `resource "azurerm_resource_group" "index_rg"` — placeholder resource group used to persist the `latest_instance` as a **tag**:
    - Name: `index-${var.project_name}-${var.environment}`
    - Location: `var.region`
    - Tag: `latest_instance = var.latest_instance`
- `backend.tf`
  - Declares `backend "azurerm"` so state is stored in Azure Storage (backend details are provided during `terraform init`).
- `outputs.tf`
  - `output "latest_instance"` — exposes the current `latest_instance` value.
  - `output "resource_group_name"` — exposes the name of the index resource group.

### How It Works

1. You run a plan/apply on the index configuration with the desired `latest_instance` value.
2. Terraform creates or updates the `index_rg` resource group and writes the `latest_instance` into its tags.
3. The state file, stored in the shared storage account, contains the current number.
4. The deploy stack reads this via Terraform remote state to know what the last deployed instance was and to compute the next one.

---

## Deploy Stack (`terraform/deploy`)

### Purpose

The deploy stack provisions a **complete Azure environment instance** (e.g. instance `001`) for a particular project and environment.

Resources created include:

- Azure Resource Group
- Azure SQL Server and Database (Basic)
- Azure Storage Account with hierarchical namespace (ADLS Gen2)
- Azure Databricks Workspace
- Azure Key Vault
- Azure OpenAI account
- Azure Document Intelligence account
- Azure Data Factory
- Linux App Service Plan and Linux Web App
- Linux Function App Plan and Linux Function App

### Key Files and Constructs

- `main.tf`
  - `provider "azurerm"` — configures the AzureRM provider.
  - `resource "azurerm_resource_group" "main"` — main resource group; name constructed from locals, e.g. `rg-sandbox-sea-001`.
  - `resource "azurerm_mssql_server" "sql"` and `resource "azurerm_mssql_database" "db"` — Azure SQL server and database (Basic SKU).
  - `resource "azurerm_storage_account" "storage"` — storage account with `is_hns_enabled = true` (Data Lake Gen2).
  - `resource "azurerm_databricks_workspace" "dbw"` — Databricks workspace.
  - `resource "azurerm_key_vault" "kv"` — Key Vault with purge protection enabled.
  - `data "azurerm_client_config" "current"` — reads current client/tenant details.
  - `resource "azurerm_cognitive_account" "openai"` — Azure OpenAI account (`kind = "OpenAI"`, SKU `S0`).
  - `resource "azurerm_cognitive_account" "docintel"` — Azure Document Intelligence account (`kind = "FormRecognizer"`, SKU `S0`).
  - `resource "azurerm_data_factory" "adf"` — Azure Data Factory instance.
  - `resource "azurerm_service_plan" "asp-app"` and `resource "azurerm_linux_web_app" "app"` — App Service Plan and Linux Web App.
  - `resource "azurerm_service_plan" "asp-func"` and `resource "azurerm_linux_function_app" "func"` — Function App Plan and Linux Function App.

- `variables.tf`
  - Core environment:
    - `variable "environment"` — e.g. `sandbox`, `dev`, `test`, `prod`.
    - `variable "project_name"` — project name.
    - `variable "owner_email"` — owner email (for tags).
    - `variable "cost_center_code"` — cost center (for tags).
    - `variable "instance_number"` — numeric instance identifier; defaults to `1`.
  - Regions:
    - `variable "region"` / `variable "region_code"` — default region and its code (e.g. `southeastasia` / `sea`).
    - `variable "ai_region"` / `variable "ai_region_code"` — AI region and its code (e.g. `eastus` / `eus`).
  - Naming & tags:
    - `variable "resource_prefix"` — optional prefix added to resource names.
    - `variable "tags"` — map of tags applied to all resources.
  - Other:
    - `variable "vm_size"` — default `Standard_B1s` (currently unused).
    - `variable "storage_account_tier"` and `variable "storage_replication_type"` — defaults for storage.
    - `variable "monitoring_enabled"` and `variable "alert_email"` — reserved for future monitoring features.

- `locals.tf`
  - `data "terraform_remote_state" "index"` — reads the index stack state from Azure Storage (`rg-tfstate/st<project>tfstate/tfstate/index.tfstate`).
  - `local.next_instance_number` — calculated as `data.terraform_remote_state.index.outputs.latest_instance + 1`.
  - `local.instance` — zero-padded instance string (e.g. `001`, `002`) built from `var.instance_number`.
  - `local.default_basename` — `${var.project_name}-${var.environment}-${var.region_code}-${local.instance}` plus optional prefix.
  - `local.ai_basename` — `${var.project_name}-${var.environment}-${var.ai_region_code}-${local.instance}` plus optional prefix.
  - `local.rg_name` — resource group name built from `local.default_basename`.
  - `local.storage_account_name` — normalized storage account name based on project, environment, and instance.
  - `local.merged_tags` — merges base `var.tags` with concrete `Project`, `Environment`, `Owner`, and `Cost Center` values.

---

## Remote State & Index Integration

Remote state is used to allow the deploy stack to **discover the latest instance number** recorded by the index stack.

- The index stack uses an AzureRM backend so its state is stored in Azure Storage.
- The deploy stack reads this state using `data "terraform_remote_state" "index"`.
- From that it derives `local.next_instance_number = latest_instance + 1`.

In the current setup, you still manually supply `instance_number` when deploying. You can extend the configuration to automatically use `local.next_instance_number` if you want Terraform to fully control instance sequencing.

---

## Helper Scripts

### Index Stack Script (`terraform/index/terraform-instance-deploy.sh`)

This script automates the typical Terraform workflow for the index stack.

It expects the following environment variables (for service principal authentication):

- `ARM_CLIENT_ID`
- `ARM_CLIENT_SECRET`
- `ARM_TENANT_ID`
- `ARM_SUBSCRIPTION_ID`

Workflow:

1. Changes directory into the Terraform code (`TF_DIR`, default `./`).
2. Runs `terraform init` with explicit `-backend-config` values pointing to:
   - Resource group: `rg-tfstate`
   - Storage account: `st<project>tfstate`
   - Container: `tfstate`
   - Key: `index.tfstate`
3. Runs `terraform plan` for the index stack with hard-coded example values:
   - `project_name=<project>`
   - `environment=sandbox`
   - `region=southeastasia`
   - `latest_instance=0`
4. Optionally runs `terraform apply` if `APPLY=true` is set.

You can modify the script to take these values as arguments or pipeline variables instead of hard-coding them.

### Deploy Stack Script (`terraform/deploy/terraform-deploy.sh`)

This script automates the Terraform workflow for the deploy stack.

It expects the same `ARM_*` environment variables for Azure authentication.

Workflow:

1. Changes directory into the Terraform code (`TF_DIR`, default `./`).
2. Runs `terraform init`.
3. Runs `terraform plan` (writing to `tfplan`).
4. Optionally runs `terraform apply` if `APPLY=true` is set.

By default it does not pass `-var` or `-var-file`, so it relies on:

- Default values in `variables.tf`, and/or
- One or more `*.auto.tfvars` files in the same directory (for example `terraform.auto.tfvars`).

---

## Prerequisites

### Tooling

- Terraform CLI (1.x recommended).
- Azure CLI or a service principal with sufficient rights in your subscription.

### Azure Resources for Remote State

You need a resource group, storage account, and container for Terraform state. The examples assume:

- Resource group: `rg-tfstate`
- Storage account: `st<project>tfstate`
- Blob container: `tfstate`

### Authentication

For local development you can either:

- Run `az login` and ensure your default subscription is set, or
- Export the `ARM_*` environment variables for a service principal:

```bash
export ARM_CLIENT_ID="<client-id>"
export ARM_CLIENT_SECRET="<client-secret>"
export ARM_TENANT_ID="<tenant-id>"
export ARM_SUBSCRIPTION_ID="<subscription-id>"
```

In CI/CD, set these as secret variables in your pipeline configuration.

---

## Configuration

### Index Stack Inputs

The main inputs for the index stack are:

- `project_name` — project identifier (required).
- `environment` — environment name (required).
- `region` — Azure location for the index resource group (required).
- `latest_instance` — current latest instance number (default `0`).

Update `latest_instance` when you add new environment instances so the index reflects reality.

### Deploy Stack Inputs

The main inputs for the deploy stack (from `variables.tf`) are:

- `project_name` — project identifier.
- `environment` — environment name (`sandbox` by default).
- `owner_email` — owner email address (used as a tag).
- `cost_center_code` — cost center code (used as a tag).
- `instance_number` — numeric instance identifier (default `1`).
- `region`, `region_code` — region and code for the core resources.
- `ai_region`, `ai_region_code` — region and code for AI workloads.
- `resource_prefix` — optional prefix for all names (default empty).
- `tags` — base tag map applied to all resources.
- `vm_size` — VM size (currently unused).
- `storage_account_tier`, `storage_replication_type` — default storage settings.
- `monitoring_enabled`, `alert_email` — for future monitoring features.

Example `sandbox.tfvars` file:

```hcl
project_name      = "<project>"
environment       = "sandbox"
owner_email       = "owner@example.com"
cost_center_code  = "CC1234"
instance_number   = 1

region            = "southeastasia"
region_code       = "sea"
ai_region         = "eastus"
ai_region_code    = "eus"

resource_prefix   = ""
tags = {
  Project       = "<project>"
  Environment   = "Sandbox"
  Owner         = "Data Platform Team"
  "Cost Center" = "CC1234"
}
```

---

## Usage

### 1. Prepare Remote State Storage

Create (once per subscription/environment) a resource group, storage account, and container for Terraform state:

- Resource group: `rg-tfstate`
- Storage account: `st<project>tfstate`
- Container: `tfstate`

### 2. Initialize and Run the Index Stack

From the `terraform/index` directory:

```bash
cd terraform/index

# Authenticate (az login or export ARM_* variables)

terraform init \
  -backend-config="resource_group_name=rg-tfstate" \
  -backend-config="storage_account_name=st<project>tfstate" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=index.tfstate"

terraform plan \
  -var="project_name=<project>" \
  -var="environment=sandbox" \
  -var="region=southeastasia" \
  -var="latest_instance=0" \
  -out="tfplan"

terraform apply "tfplan"
```

Or use the helper script:

```bash
cd terraform/index
APPLY=true ./terraform-instance-deploy.sh
```

### 3. Configure Deploy Stack Variables

From the `terraform/deploy` directory, create an environment-specific `*.tfvars` file such as `sandbox.tfvars` (see the example above).

Ensure that:

- `instance_number` is set to the instance you want to deploy (e.g. `1` for the first instance).
- `region`/`region_code` and `ai_region`/`ai_region_code` match your target regions.

### 4. Initialize and Run the Deploy Stack

From the `terraform/deploy` directory:

```bash
cd terraform/deploy

terraform init

terraform plan \
  -var-file="sandbox.tfvars" \
  -out="tfplan"

terraform apply "tfplan"
```

Or using the helper script (relying on `*.auto.tfvars` if present):

```bash
cd terraform/deploy
APPLY=true ./terraform-deploy.sh
```

### 5. Deploying Additional Instances

To deploy a new instance (e.g. `002`):

1. Decide your next instance number and update the index stack by setting `latest_instance` accordingly, then re-apply the index stack.
2. In your deploy stack `*.tfvars` file, set `instance_number` to the same new value.
3. Run `terraform plan` and `terraform apply` again for the deploy stack.

You can refactor the configuration to use `local.next_instance_number` automatically, but the current setup keeps explicit control via the `instance_number` variable.

### 6. Destroying an Environment Instance

To destroy a specific instance:

```bash
cd terraform/deploy
terraform destroy -var-file="sandbox.tfvars"
```

This destroys all resources created for that instance. If you maintain the index manually, remember to update `latest_instance` as appropriate.

---

## Extending the Configuration

Some common extension ideas:

- **Monitoring & alerting**: wire `monitoring_enabled` and `alert_email` into Azure Monitor, Log Analytics, or Application Insights.
- **Networking**: introduce VNets/subnets (variables for these are already stubbed out) and attach services to private networks.
- **Secrets & configuration**: store secrets in Key Vault and reference them from App Service and Function App settings.
- **Automation**: parameterize the shell scripts for use in CI/CD (e.g. pass project, environment, and instance number as pipeline variables).
