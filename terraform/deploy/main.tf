provider "azurerm" {
  features {}
  subscription_id = "XXX"
}

locals {
  region              = "southeastasia"
  ai_region           = "eastus"
  project             = var.project_name
  blob_project_name   = local.storage_account_name
  env                 = var.environment
  instance            = var.instance_number
  rg_name             = "rg-${local.env}-sea-${local.instance}"
}

resource "azurerm_resource_group" "main" {
  name     = local.rg_name
  location = local.region
  tags     = local.merged_tags
}

### Azure SQL Database (Basic Tier) ###
resource "azurerm_mssql_server" "sql" {
  name                         = "sql-${local.env}-sea-${local.instance}"
  resource_group_name          = azurerm_resource_group.main.name
  location                     = local.region
  version                      = "12.0"
  administrator_login          = "XXX"
  administrator_login_password = "XXX"
  tags                         = local.merged_tags
}

resource "azurerm_mssql_database" "db" {
  name                = "sqldb-${local.env}-sea-${local.instance}"
  server_id = azurerm_mssql_server.sql.id
  sku_name            = "Basic"
  tags     = local.merged_tags
}

### Azure Storage Account with HNS enabled (Gen2) ###
resource "azurerm_storage_account" "storage" {
  name                     = "st${local.blob_project_name}${local.env}${local.instance}" # must be globally unique and lowercase
  resource_group_name      = azurerm_resource_group.main.name
  location                 = local.region
  account_tier             = "Standard"
  account_replication_type = "LRS"
  is_hns_enabled           = true
  tags                     = local.merged_tags
}

### Azure Databricks Workspace (Premium) ###
resource "azurerm_databricks_workspace" "dbw" {
  name                = "dbw-${local.env}-sea-${local.instance}"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.region
  sku                 = "premium"
  tags                = local.merged_tags
}

### Azure Key Vault (Standard) ###
resource "azurerm_key_vault" "kv" {
  name                        = "kv-${local.blob_project_name}-${local.env}-sea-${local.instance}"
  resource_group_name         = azurerm_resource_group.main.name
  location                    = local.region
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  sku_name                    = "standard"
  purge_protection_enabled    = true
  tags                        = local.merged_tags
}

data "azurerm_client_config" "current" {}

### Azure OpenAI (S0 Tier) ###
resource "azurerm_cognitive_account" "openai" {
  name                = "oai-${local.env}-eus-${local.instance}"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.ai_region
  kind                = "OpenAI"
  sku_name            = "S0"
  tags                = local.merged_tags
}

### Azure Document Intelligence (S0 Tier) ###
resource "azurerm_cognitive_account" "docintel" {
  name                = "di-${local.env}-eus-${local.instance}"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.ai_region
  kind                = "FormRecognizer"
  sku_name            = "S0"
  tags                = local.merged_tags
}

### Azure Data Factory ###
resource "azurerm_data_factory" "adf" {
  name                = "adf-${local.env}-sea-${local.instance}"
  location            = local.region
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.merged_tags
}

### Azure App Service Plan (Linux, F1) ###
resource "azurerm_service_plan" "asp-app" {
  name                = "asp-app-${local.env}-sea-${local.instance}"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.region
  os_type             = "Linux"
  sku_name            = "B1"
  tags                = local.merged_tags
}

resource "azurerm_linux_web_app" "app" {
  name                = "app-${local.env}-sea-${local.instance}"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.region
  service_plan_id     = azurerm_service_plan.asp-app.id
  tags                = local.merged_tags

  site_config {}
}


### Azure Function App (Linux, Y1) ###
resource "azurerm_service_plan" "asp-func" {
  name                = "asp-func-${local.env}-sea-${local.instance}"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.region
  os_type             = "Linux"
  sku_name            = "Y1"
  tags                = local.merged_tags
}

resource "azurerm_linux_function_app" "func" {
  name                = "func-${local.env}-sea-${local.instance}"
  resource_group_name = azurerm_resource_group.main.name
  location            = local.region

  storage_account_name       = azurerm_storage_account.storage.name
  storage_account_access_key = azurerm_storage_account.storage.primary_access_key
  service_plan_id            = azurerm_service_plan.asp-func.id
  tags                       = local.merged_tags
  site_config {}
}

data "azurerm_client_config" "current" {}