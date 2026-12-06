terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }

  # Partial backend config: the pipelines pass resource group, storage account, container and key
  # with -backend-config (see pipelines/README.md). Local tests use `terraform init -backend=false`.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}

  # null falls back to ARM_SUBSCRIPTION_ID, which the pipelines set from the service connection.
  subscription_id = var.subscription_id

  # azurerm 5.x no longer registers Resource Providers automatically. Register only what this stack uses.
  resource_providers_to_register = [
    "Microsoft.Insights",
    "Microsoft.KeyVault",
    "Microsoft.ManagedIdentity",
    "Microsoft.OperationalInsights",
    "Microsoft.ServiceBus",
    "Microsoft.Storage",
    "Microsoft.Web",
  ]
}
