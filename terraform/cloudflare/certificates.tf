variable "armada_dns_token" {
  description = "Cloudflare DNS-01 token restricted to meyleh.me on Armada."
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false
}

resource "kubernetes_secret_v1" "dns01" {
  metadata {
    name      = "cloudflare-dns01"
    namespace = "cert-manager"
  }

  data_wo = {
    "api-token" = var.armada_dns_token
  }
  data_wo_revision = 1
}
