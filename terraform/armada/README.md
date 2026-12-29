# Armada application credentials

Flux owns the [Keel release](../../hosts/armada/cluster/infra/keel.yaml),
namespace and username. Terraform provisions the password in the
`keel/keel-admin` Secret. No password goes into Helm values or outputs.
An ephemeral random password and the Kubernetes provider's write-only
`data_wo` keep the value out of plans and state.

## Provision or rotate

Use Terraform 1.11+ and the private `.kubectl.yaml` at the repo root.
On a fresh cluster, wait for Flux to create the `keel` namespace. Keel
will wait for the Secret before it can start.

Run these commands from `terraform/armada`.

```sh
terraform init -backend-config=../backend.conf
terraform plan
terraform apply
```

For rotation, increment `keel.meyleh.me/password-revision` in the release,
apply Terraform **before pushing**, then push the change. Terraform updates
the Secret and Flux rolls the pod when the annotation changes. A normal
apply with an unchanged revision keeps the existing password. Terraform
cannot detect edits to the password itself.

## Sign in

After Pocket ID, use the Keel username in `extraEnv`. From the repo root,
copy the password directly to the Wayland clipboard without printing it.
Use a trusted clipboard and clear it after saving the password.

```sh
kubectl --kubeconfig=.kubectl.yaml -n keel get secret keel-admin \
  -o jsonpath='{.data.BASIC_AUTH_PASSWORD}' | base64 --decode | wl-copy --sensitive --paste-once
```
