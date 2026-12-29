variable "tailnet_owner" {
  description = "Pocket ID login allowed to assign server tags and connect to both servers."
  type        = string
  nullable    = false
}

resource "tailscale_acl" "tailnet" {
  acl = templatefile("${path.module}/policy.json.tftpl", { owner = var.tailnet_owner })

  lifecycle {
    prevent_destroy = true
  }
}

resource "tailscale_dns_preferences" "tailnet" {
  magic_dns = true
}
