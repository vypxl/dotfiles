# Cloudflare for Armada

Terraform manages the tunnel, its routes, proxied DNS records and the
`default/cloudflared` Kubernetes Secret. Flux manages the Deployment in
[`cloudflared.yaml`](../../hosts/armada/cluster/infra/cloudflared.yaml).
Keel checks the `latest` image digest every six hours. The container's
`--no-autoupdate` flag leaves binary updates to Keel.

## First apply

Use Terraform 1.11+ and a working Armada kubeconfig at the repository root
(`.kubectl.yaml`). Keep that endpoint reachable over the VPN after lockdown.
The backend uses `../backend.conf` and the separate OCI object
`cloudflare/terraform.tfstate`. No OCI CLI session is required.

In this directory Terraform reads two Git-ignored files automatically.

- `terraform.tfvars` contains `cloudflare_account_id`.
- `secrets.auto.tfvars` contains `cloudflare_api_token`. Keep mode `0600`.
  Scope the token to the account owning `meyleh.me` with
  [Cloudflare Tunnel Write](https://developers.cloudflare.com/tunnel/reference/tunnel-tokens/)
  and Zone Read. Add DNS Edit for the zone before publishing any hostnames.

On a fresh checkout, if those values are already in the parent stack's
files, link them once from here with `ln -s ../terraform.tfvars ../secrets.auto.tfvars .`.
With shared files Terraform warns about unused OCI variables.

```sh
terraform init -backend-config=../backend.conf
terraform plan
terraform apply
```

Expect a tunnel, a 404-only configuration and one Secret. **Apply before
pushing the Flux change** so the connector can start when Flux reconciles.
Verify with `kubectl -n default rollout status deployment/cloudflared` using
the Armada kubeconfig. Run `terraform test` for the mock plans.

## Credentials and updates

The Cloudflare provider's token data source would save the connector token
in state. Instead, the [REST provider](https://registry.terraform.io/providers/magodo/restful/latest/docs/ephemeral-resources/resource)
uses the same ephemeral API credential to fetch the token in memory from
Cloudflare. The Kubernetes provider writes it through `data_wo`. Neither
credential belongs in Git, Terraform outputs or state. Restrict Kubernetes
Secret access and keep provider debug logging off.

After rotating the tunnel token, increment the pod template's
`cloudflared.meyleh.me/token-revision` annotation in Git. Run `terraform apply`
before pushing. The new revision makes Terraform rewrite the Secret, then
Flux rolls the pods to pick up the change. Terraform cannot detect changes
to write-only data on its own.

## Publication

Coordinate the Pocket ID URL, passkeys and OIDC migration separately.
To publish it, change the default of `published_apps` in `armada.tf` to
`["id.meyleh.me"]` and review the plan. Removing the selection withdraws
the DNS record and route. Add other approved origins individually and
import any existing records before managing them. Leave private names,
mail and the unrelated `lab.meyleh.me` address alone.
