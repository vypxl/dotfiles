terraform {
  required_version = ">= 1.11.0"

  required_providers {
    tailscale = {
      source  = "tailscale/tailscale"
      version = "~> 0.30.0"
    }
  }

  # Same OCI Object Storage bucket as the compute stack, independent state.
  backend "s3" {
    bucket = "terraform-state"
    key    = "tailscale/terraform.tfstate"
    region = "us-east-1"

    endpoints = { s3 = "https://zr0lewt7dddt.compat.objectstorage.eu-zurich-1.oraclecloud.com" }

    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    use_path_style              = true
  }
}

variable "tailscale_oauth_client_id" {
  type     = string
  nullable = false
}

variable "tailscale_oauth_client_secret" {
  type      = string
  sensitive = true
  ephemeral = true
  nullable  = false
}

provider "tailscale" {
  oauth_client_id     = var.tailscale_oauth_client_id
  oauth_client_secret = var.tailscale_oauth_client_secret
}
