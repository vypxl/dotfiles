mock_provider "kubernetes" {}
mock_provider "random" {}

run "external_keel_password" {
  command = plan

  assert {
    condition = (
      kubernetes_secret_v1.keel.metadata[0].namespace == "keel" &&
      kubernetes_secret_v1.keel.metadata[0].name == "keel-admin" &&
      kubernetes_secret_v1.keel.data_wo_revision > 0 &&
      !local.keel.spec.values.secret.create &&
      !can(local.keel.spec.values.basicauth.password) &&
      length([for item in local.keel.spec.values.extraEnv : item if item.name == "BASIC_AUTH_USER" && item.value != ""]) == 1 &&
      !contains(local.keel.spec.values.extraEnv[*].name, "BASIC_AUTH_PASSWORD")
    )
    error_message = "Keel must take its username from Helm and password from the external Secret."
  }
}
