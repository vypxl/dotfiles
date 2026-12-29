# armada — Installation Guide

## Firewall and recovery

Keep the OCI VNIC on `eth0`. The NixOS firewall loads [edge.nft](edge.nft)
before Kubernetes redirects inbound traffic. Only return traffic, DHCP,
ICMPv6 and the IPv4 SSH recovery path pass this filter on that interface.
OCI blocks unsolicited TCP and UDP by default. Use the
[temporary /32 rule](../../terraform/README.md#emergency-ssh-if-tailscale-is-down)
for emergency access. Verify private SSH and Kubernetes access after a change.
Native Tailscale traffic follows the [tailnet policy](../../terraform/tailscale).

## Private applications

Connect to Tailscale and open [Homepage](https://home.meyleh.me).
Homepage and [Keel](https://keel.meyleh.me) use [Tinyauth](https://auth.meyleh.me).
[Papra](https://docs.meyleh.me) uses Pocket ID directly. Email intake is disabled.
Register `https://docs.meyleh.me/api/auth/oauth2/callback/pocketid` for Papra.

Terraform in `terraform/cloudflare` creates the DNS aliases and the cert-manager
DNS-01 token Secret. Flux manages the certificates and the Traefik allowlist.
If Armada's Tailscale IP changes, update both `dns.tf` and
`cluster/infra/traefik.yaml`. Check the client IP after k3s upgrades because
`Service.spec.externalIPs` is deprecated. The public IP must reject all four
hosts even with a forged X-Forwarded-For header.

## TinyAuth & Pocket ID

- On a fresh installation, open `https://id.meyleh.me/setup` and create the admin account.

In the Pocket ID admin UI:

1. Go to **OIDC Clients** → **Create**
2. Set:
   - **Name:** `Tinyauth`
   - **Callback URL:** `https://auth.meyleh.me/api/oauth/callback/pocketid`
3. Save, then generate a **Client Secret**
4. Set the client ID in `cluster/apps/auth/tinyauth.yaml`.
5. Save only the client secret in the `tinyauth` entry of `cluster/apps/auth/secrets.yaml` with SOPS.

## Keel

Flux creates the `keel` namespace. Apply [Armada Terraform](../../terraform/armada)
once it exists so Keel can start and the infra reconciliation can complete.

## Pocket ID hostname changes

Check client launch URLs as well as callbacks before retiring old DNS records.
Tinyauth and Papra use separate launch and callback fields.

For BookOrbit, verify a local administrator login and back up the database
before changing the issuer. Existing account links include the issuer URL.
Preserve those links when moving to `https://id.meyleh.me`, update the
Pocket ID callback to the one BookOrbit generates for `books.meyleh.me`,
and verify that both linked identities open the expected libraries.

## Kubernetes OIDC

K3s uses the Pocket ID issuer and `kubernetes` audience from
`configuration.nix`. Leave that client in Pocket ID. Headlamp is retired
and its client secret is no longer deployed.
