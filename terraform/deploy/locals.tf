data "terraform_remote_state" "index" {
  backend = "azurerm"
  config = {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "st<project>tfstate"
    container_name       = "tfstate"
    key                  = "index.tfstate"
  }
}

locals {
    next_instance_number    = data.terraform_remote_state.index.outputs.latest_instance + 1
    instance                = format("%03d", var.instance_number)
    prefix                  = var.resource_prefix != "" ? "$var.resource_prefix-" : ""
    default_basename        = "${local.prefix}${var.project_name}-${var.environment}-${var.region_code}-${local.instance}"
    ai_basename             = "${local.prefix}${var.project_name}-${var.environment}-${var.ai_region_code}-${local.instance}"
    rg_name                 = "rg-${local.default_basename}"
    storage_account_name    = lower(replace("st${var.project_name}${var.environment}${local.instance}", "-", ""))
    merged_tags             = merge(
        var.tags,
        {
            "Project"     = var.project_name
            "Environment" = var.environment
            "Owner"    = var.owner_email
            "Cost Center" = var.cost_center_code
        }
    )
}