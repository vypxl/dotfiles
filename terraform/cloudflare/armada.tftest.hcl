mock_provider "cloudflare" {}
mock_provider "restful" {}
mock_provider "kubernetes" {}

variables {
  cloudflare_api_token  = "test-only"
  cloudflare_account_id = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
}

override_data {
  target = data.cloudflare_zone.meyleh
  values = {
    id      = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    account = { id = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" }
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
