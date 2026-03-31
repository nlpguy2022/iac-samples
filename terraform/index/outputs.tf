output "latest_instance" {
  value = var.latest_instance
}

# Optionally, expose the resource group name too
output "resource_group_name" {
  value = azurerm_resource_group.index_rg.name
}
