data "cloudflare_zone" "meyleh" {
  filter = {
    name    = "meyleh.me"
    account = { id = var.cloudflare_account_id }
  }
}

locals {
  account_id = data.cloudflare_zone.meyleh.account.id

  # Only exact hostnames in published_apps are routed to these Services.
  origins = {
    "cirprin-os.meyleh.me" = "http://morgaraks-dungeon.default.svc.cluster.local:3000"
    "id.meyleh.me"         = "http://pocket-id.auth.svc.cluster.local:1411"
  }
  routes = { for name in var.published_apps : name => local.origins[name] }
}

variable "published_apps" {
  type        = set(string)
  default     = ["cirprin-os.meyleh.me", "id.meyleh.me"]
  description = "Exact public hostnames on Armada. All other traffic receives a 404."
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "armada" {
  account_id = local.account_id
  name       = "armada"
  config_src = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "armada" {
  account_id = local.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.armada.id

  config = {
    ingress = concat(
      [for hostname, service in local.routes : { hostname = hostname, service = service }],
      [{ service = "http_status:404" }]
    )
  }
}

resource "cloudflare_dns_record" "armada" {
  for_each = local.routes

  zone_id = data.cloudflare_zone.meyleh.id
  name    = each.key
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.armada.id}.cfargotunnel.com"
  proxied = true
  ttl     = 1

  depends_on = [cloudflare_zero_trust_tunnel_cloudflared_config.armada]
}
