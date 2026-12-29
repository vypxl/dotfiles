locals {
  manifests = [for doc in split("\n---\n", file("${path.module}/../../hosts/armada/cluster/infra/keel.yaml")) : yamldecode(doc)]
  keel      = one([for doc in local.manifests : doc if doc.kind == "HelmRelease" && doc.metadata.name == "keel"])
  revision  = tonumber(local.keel.spec.values.podAnnotations["keel.meyleh.me/password-revision"])
}

ephemeral "random_password" "keel" {
  length  = 40
  special = false
}

resource "kubernetes_secret_v1" "keel" {
  metadata {
    namespace = local.keel.metadata.namespace
    name      = local.keel.spec.values.secret.name
  }

  data_wo = {
    BASIC_AUTH_PASSWORD = ephemeral.random_password.keel.result
  }
  data_wo_revision = local.revision

  lifecycle {
    precondition {
      condition     = local.revision >= 1 && floor(local.revision) == local.revision && !local.keel.spec.values.secret.create
      error_message = "Use a positive integer password revision and disable Helm secret creation."
    }
  }
}
