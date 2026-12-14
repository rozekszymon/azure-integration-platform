terraform {
  required_version = ">= 1.11"

  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = ">= 2.12, < 3.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    time = {
      source  = "hashicorp/time"
      version = ">= 0.12, < 1.0"
    }
  }

  # Partial backend config: the pipelines pass resource group, storage account, container and key
  # with -backend-config (see pipelines/README.md). Local tests use `terraform init -backend=false`.
  backend "azurerm" {}
}

provider "azurerm" {
  features {
    # The storage accounts are created through Azure Resource Manager only. Without this, refreshing a
    # storage account calls its data plane, which a locked-down storage firewall (network_mode) rejects.
    storage {
      data_plane_available = false
    }
  }

  # null falls back to ARM_SUBSCRIPTION_ID, which the pipelines set from the service connection.
  subscription_id = var.subscription_id

  # azurerm 5.x no longer registers Resource Providers automatically. Register only what this stack uses.
  resource_providers_to_register = [
    "Microsoft.Insights",
    "Microsoft.KeyVault",
    "Microsoft.ManagedIdentity",
    "Microsoft.Network",
    "Microsoft.OperationalInsights",
    "Microsoft.ServiceBus",
    "Microsoft.Storage",
    "Microsoft.Web",
  ]
}

# Creates the storage tables through Azure Resource Manager. Reads the same ARM_* settings as azurerm.
provider "azapi" {
  subscription_id = var.subscription_id
}
