variable "environment" {
    description = "Deployment environment (e.g., sandbox, dev, test, prod)"
    type        = string
    default     = "sandbox"
}

variable "project_name" {
    description = "Name of the project"
    type        = string
}

variable "owner_email" {
    description = "Project owner email address"
    type        = string
}

variable "cost_center_code" {
    description = "Cost center code"
    type        = string
}

variable "instance_number" {
    description = "Instance number for resource naming"
    type        = number
    default     = 1
}

variable "region" {
    description = "Azure region for default resource deployment"
    type        = string
    default     = "southeastasia"
}

variable "region_code" {
    description = "Azure region code for default resource deployment"
    type        = string
    default     = "sea"
}

variable "ai_region" {
    description = "Azure region for AI resource deployment"
    type = string
    default = "eastus"
}

variable "ai_region_code" {
    description = "Azure region code for AI resource deployment"
    type = string
    default = "eus"
}

variable "resource_prefix" {
    description = "Prefix for naming resources"
    type        = string
    default     = ""
}

variable "tags" {
    description = "Tags to apply to all resources"
    type        = map(string)
    default     = {
        "Project"       = "Default Project"
        "Environment"   = "Default Environment"
        "Owner"         = "Default Owner"
        "Cost Center"    = "Default Cost Center"
    }
}

# variable "vnet_name" {
#     description = "Name of Virtual Network"
#     type        = string
# }

# variable "subnet_names" {
#     description = "List of subnet names"
#     type        = list(string)
# }

variable "vm_size" {
    description = "Virtual Machine size"
    type        = string
    default     = "Standard_B1s"
}

# variable "storage_account_name" {
#   description = "Storage account name"
#   type        = string
# }

variable "storage_account_tier" {
  description = "Storage account performance tier"
  type        = string
  default     = "Standard"
}

variable "storage_replication_type" {
  type        = string
  default     = "LRS"
}

# variable "admin_password" {
#   description = "Administrator password"
#   type        = string
#   sensitive   = true
# }

# variable "ssh_key_name" {
#   description = "SSH key name for VM access"
#   type        = string
# }

# variable "db_username" {
#   description = "Database username"
#   type        = string
# }

# variable "db_password" {
#   description = "Database password"
#   type        = string
#   sensitive   = true
# }

variable "monitoring_enabled" {
  description = "Flag to enable/disable monitoring"
  type        = bool
  default     = false
}

variable "alert_email" {
  description = "Email address for alerts"
  type        = string
}
