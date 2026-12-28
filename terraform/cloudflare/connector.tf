# The Cloudflare token data source would persist the credential in state.
ephemeral "restful_resource" "connector" {
  method               = "GET"
  path                 = "/client/v4/accounts/${local.account_id}/cfd_tunnel/${cloudflare_zero_trust_tunnel_cloudflared.armada.id}/token"
  use_sensitive_output = true
}

locals {
  connector      = yamldecode(file("${path.module}/../../hosts/armada/cluster/infra/cloudflared.yaml"))
  token_revision = tonumber(local.connector.spec.template.metadata.annotations["cloudflared.meyleh.me/token-revision"])
}

resource "kubernetes_secret_v1" "connector" {
  metadata {
    name      = local.connector.metadata.name
    namespace = local.connector.metadata.namespace
  }

  data_wo = {
    TUNNEL_TOKEN = ephemeral.restful_resource.connector.sensitive_output.result
  }
  # Bumping this pod annotation rewrites the Secret and rolls the Flux Deployment.
  data_wo_revision = local.token_revision

  lifecycle {
    replace_triggered_by = [cloudflare_zero_trust_tunnel_cloudflared.armada.id]

    precondition {
      condition     = local.token_revision >= 1
      error_message = "The Kubernetes provider requires a positive write-only Secret revision."
    }
  }
}
