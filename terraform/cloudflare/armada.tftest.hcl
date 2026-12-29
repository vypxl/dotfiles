mock_provider "cloudflare" {}
mock_provider "restful" {}
mock_provider "kubernetes" {}

variables {
  cloudflare_api_token  = "test-only"
  armada_dns_token      = "test-dns-only"
  cloudflare_account_id = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
}

override_data {
  target = data.cloudflare_zone.meyleh
  values = {
    id      = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    account = { id = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" }
  }
}

override_data {
  target = data.cloudflare_dns_record.wan
  values = {
    content = "192.0.2.10"
  }
}

run "current_publication" {
  command = plan

  assert {
    condition = (
      length(cloudflare_dns_record.armada) == 2 &&
      cloudflare_dns_record.armada["cirprin-os.meyleh.me"].proxied &&
      cloudflare_dns_record.armada["id.meyleh.me"].proxied &&
      length(cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress) == 3 &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[0].hostname == "cirprin-os.meyleh.me" &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[0].service == "http://morgaraks-dungeon.default.svc.cluster.local:3000" &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[1].hostname == "id.meyleh.me" &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[1].service == "http://pocket-id.auth.svc.cluster.local:1411" &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[2].service == "http_status:404"
    )
    error_message = "Only Cirprin and Pocket ID should be public, with a final 404 rule."
  }

  assert {
    condition = (
      !cloudflare_dns_record.lab.proxied && cloudflare_dns_record.lab.content == "192.0.2.10" &&
      !cloudflare_dns_record.vpn.proxied && cloudflare_dns_record.vpn.content == "lab.meyleh.me"
    )
    error_message = "The dynamic home address and VPN must remain DNS-only."
  }
}

run "tailnet_dns" {
  command = plan

  assert {
    condition = (
      toset(keys(cloudflare_dns_record.tailnet)) == toset(["armada", "scoria"]) &&
      alltrue([for host, record in cloudflare_dns_record.tailnet :
        record.name == "${host}.meyleh.me" && record.type == "A" && !record.proxied &&
        cidrhost("${record.content}/10", 0) == "100.64.0.0"
      ])
    )
    error_message = "Only the two server names should have DNS-only records in Tailscale's 100.64.0.0/10 range."
  }

  assert {
    condition = (
      toset(keys(cloudflare_dns_record.armada_private)) == toset(["auth", "docs", "home", "keel", "mc"]) &&
      alltrue([for host, record in cloudflare_dns_record.armada_private :
        record.name == "${host}.meyleh.me" && record.type == "CNAME" && !record.proxied &&
        record.content == "armada.meyleh.me"
      ])
    )
    error_message = "Private Armada aliases must point directly to the Tailscale host without proxying."
  }

  assert {
    condition = (
      toset(keys(cloudflare_dns_record.scoria_private)) == toset(["aios", "books", "coolify", "ha", "jellyfin", "kopia", "media", "nzbget", "prowlarr", "radarr", "seafile", "sonarr", "speedtest", "syncthing", "transmission"]) &&
      alltrue([for host, record in cloudflare_dns_record.scoria_private :
        record.name == "${host}.meyleh.me" && record.type == "CNAME" && !record.proxied &&
        record.content == "scoria.meyleh.me"
      ])
    )
    error_message = "Only Scoria's private app names may point to its Tailscale host. Keep WireGuard retired."
  }
}

run "private_bootstrap" {
  command = plan
  variables {
    published_apps = []
  }

  assert {
    condition = (
      kubernetes_secret_v1.connector.metadata[0].name == local.connector.spec.template.spec.containers[0].env[0].valueFrom.secretKeyRef.name &&
      kubernetes_secret_v1.connector.metadata[0].namespace == local.connector.metadata.namespace &&
      local.connector.spec.template.spec.containers[0].env[0].valueFrom.secretKeyRef.key == "TUNNEL_TOKEN" &&
      kubernetes_secret_v1.connector.data_wo_revision >= 1
    )
    error_message = "The connector must reference the Terraform-managed Secret."
  }

  assert {
    condition = (
      length(cloudflare_dns_record.armada) == 0 &&
      length(cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress) == 1 &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[0].service == "http_status:404"
    )
    error_message = "Bootstrapping the tunnel must not expose any applications."
  }
}

run "pocket_id_only" {
  command = plan
  variables {
    published_apps = ["id.meyleh.me"]
  }

  assert {
    condition = (
      length(cloudflare_dns_record.armada) == 1 &&
      cloudflare_dns_record.armada["id.meyleh.me"].proxied &&
      length(cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress) == 2 &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[0].hostname == "id.meyleh.me" &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[0].service == "http://pocket-id.auth.svc.cluster.local:1411" &&
      cloudflare_zero_trust_tunnel_cloudflared_config.armada.config.ingress[1].service == "http_status:404"
    )
    error_message = "Only Pocket ID may be published, followed by the catch-all deny rule."
  }
}
