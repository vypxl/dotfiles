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
  [Cloudflare Tunnel Write](https://developers.cloudflare.com/tunnel/reference/tunnel-tokens/) and Workers Scripts Edit,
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
- `armada.meyleh.me` and `scoria.meyleh.me` are public DNS-only A records
  pointing to the servers' Tailscale IPv4 addresses. Check the pins in
  `dns.tf` if either node is replaced. For Armada, also update the address in
  `hosts/armada/cluster/infra/traefik.yaml`.
- DNS-only aliases `auth`, `home`, `docs`, `keel`, and `mc` point at Armada.
  Flux configures the four private HTTPS routes and DNS-01 certificates.
  Minecraft requires Tailscale access to TCP 25565.
- Scoria's private DNS-only aliases point at `scoria.meyleh.me`. Coolify
  manages the routes. See the [proxy configuration](../../hosts/scoria/README.md)
  for DNS-01 and recovery. New hostnames need both a DNS entry and a route.
- Proton Mail DNS stays outside Terraform.
- The tunnel serves `cirprin-os.meyleh.me` from the Dungeon Service on
  port 3000 and `id.meyleh.me` from Pocket ID on port 1411. Other
  hostnames reaching this tunnel receive a 404.

## Tailscale discovery

Cloudflare provisions DNS and TLS for the Worker custom domain `meyleh.me`.
The Worker serves only `GET /.well-known/webfinger` and advertises
`https://id.meyleh.me` for accounts at this domain. It does no account
lookup or authentication. All other paths return 404.

Run `node webfinger.test.mjs` here. Before [Tailscale signup](https://tailscale.com/docs/integrations/identity/custom-oidc),
check that the live issuer matches the discovery response.

```sh
curl -fsS 'https://meyleh.me/.well-known/webfinger?resource=acct:user@meyleh.me' | jq -r '.links[0].href'
curl -fsS https://id.meyleh.me/.well-known/openid-configuration | jq -r .issuer
```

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

Apply the tunnel routes before pushing the Flux changes. Check the issuer
after Pocket ID rolls out, then switch Armada's NixOS configuration so K3s
trusts the same issuer. Keep the certificate-based kubeconfig accessible.
Each user needs a new passkey on the new domain. See the
[Pocket ID recovery guide](https://pocket-id.org/docs/troubleshooting/account-recovery).

Removing a hostname from `published_apps` withdraws its DNS record and route.
Add origins individually and import any existing records before managing them.
