terraform {
  required_version = ">= 1.11.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.6"
    }
    restful = {
      source  = "magodo/restful"
      version = "~> 0.26.0"
    }
  }

  # Same OCI Object Storage bucket as the compute stack, independent state.
  backend "s3" {
    bucket = "terraform-state"
    key    = "cloudflare/terraform.tfstate"
    region = "us-east-1"

    endpoints = { s3 = "https://zr0lewt7dddt.compat.objectstorage.eu-zurich-1.oraclecloud.com" }

    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    use_path_style              = true
  }
}

variable "cloudflare_api_token" {
  type      = string
  sensitive = true
  ephemeral = true
  nullable  = false
}

variable "cloudflare_account_id" {
  type     = string
  nullable = false
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

provider "restful" {
  base_url = "https://api.cloudflare.com"
  security = {
    http = { token = { token = var.cloudflare_api_token } }
  }
}

provider "kubernetes" {
  config_path = "${path.module}/../../.kubectl.yaml"
}
