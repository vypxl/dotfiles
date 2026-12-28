# Cloudflare for Armada

Terraform manages the tunnel, its routes, selected `meyleh.me` DNS records and the
`default/cloudflared` Kubernetes Secret. Flux manages the Deployment in
[`cloudflared.yaml`](../../hosts/armada/cluster/infra/cloudflared.yaml).
Keel checks the `latest` image digest every six hours. The container's
`--no-autoupdate` flag leaves binary updates to Keel.

## Using the existing stack

Use Terraform 1.11+ and a working Armada kubeconfig at the repository root
(`.kubectl.yaml`). Keep that endpoint reachable over the VPN after lockdown.
The backend uses `../backend.conf` and the separate OCI object
`cloudflare/terraform.tfstate`. No OCI CLI session is required.

In this directory Terraform reads two Git-ignored files automatically.

- `terraform.tfvars` contains `cloudflare_account_id`.
- `secrets.auto.tfvars` contains `cloudflare_api_token`. Keep mode `0600`.
  Scope the token to the account owning `meyleh.me` with
  [Cloudflare Tunnel Write](https://developers.cloudflare.com/tunnel/reference/tunnel-tokens/)
  plus Zone Read and DNS Edit for this zone.

On a fresh checkout, if those values are already in the parent stack's
files, link them once from here with `ln -s ../terraform.tfvars ../secrets.auto.tfvars .`.
With shared files Terraform warns about unused OCI variables.

```sh
terraform init -backend-config=../backend.conf
terraform plan
terraform apply
```

Verify the connector with `kubectl -n default rollout status deployment/cloudflared`
using the Armada kubeconfig. Run `terraform test` for the mock plans.

## DNS

- UniFi updates the IPv4 address of `lab.meyleh.me`. Terraform reads the
  existing A record and ignores address changes. If it goes missing, restore
  it through DDNS and import it again before applying.
- `vpn.meyleh.me` points to `lab.meyleh.me`. Both are DNS-only.
- Proton Mail DNS stays outside Terraform.
- `cirprin-os.meyleh.me` uses the tunnel directly to the Dungeon Service
  on port 3000. Other hostnames reaching this tunnel receive a 404.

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
To publish it, add `"id.meyleh.me"` alongside `"cirprin-os.meyleh.me"` in
`published_apps` in `armada.tf`, update the publication test and review the
plan. Removing a hostname withdraws its DNS record and route. Add origins
individually and import any existing records before managing them.
