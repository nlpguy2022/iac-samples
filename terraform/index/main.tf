provider "azurerm" {
  features {}
  subscription_id = "ec14d0e2-eded-4721-99fc-d15d10f4ddf1"
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "region" {
  type = string
}

variable "latest_instance" {
  type    = number
  default = 0
}

# A placeholder resource to persist the index
resource "azurerm_resource_group" "index_rg" {
  name     = "index-${var.project_name}-${var.environment}"
  location = var.region
  tags = {
    latest_instance = var.latest_instance
  }
}
