terraform {
  required_version = ">= 1.11.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.6"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }

  backend "s3" {
    bucket = "terraform-state"
    key    = "armada/terraform.tfstate"
    region = "us-east-1"

    endpoints = { s3 = "https://zr0lewt7dddt.compat.objectstorage.eu-zurich-1.oraclecloud.com" }

    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    use_path_style              = true
  }
}

provider "kubernetes" {
  config_path = "${path.module}/../../.kubectl.yaml"
}
