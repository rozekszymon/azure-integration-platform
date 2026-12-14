terraform {
  required_version = ">= 1.11"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }

  # Own state, own pipeline: pipelines/azure-devops/resource-groups.yml passes the backend settings.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}

  subscription_id                = var.subscription_id
  resource_providers_to_register = []
}
