# armada — Installation Guide

## SOPS identities

Run `nix develop` from the repository root. The dev shell reads Thomas's
hybrid age identity from the desktop keyring under
`application=sops-age-pq-thomas`. The public recipients are in
`.sops.yaml`. Keep the personal identity in a private password manager
entry. To copy it once on Wayland from a trusted desktop, run
`get-age-key | tr -d '\n' | wl-copy --sensitive --paste-once`.

To restore a desktop keyring, run the following in the dev shell. Paste
the single private identity line at the hidden prompt.

```sh
secret-tool store --label='SOPS age PQ — Thomas (dots)' application sops-age-pq-thomas
get-age-key | age-keygen -y
sops decrypt hosts/armada/secrets.yaml >/dev/null
sops decrypt hosts/armada/cluster/apps/auth/secrets.yaml >/dev/null
sops decrypt hosts/armada/cluster/apps/secrets.yaml >/dev/null
```

Provision these files on Armada before activating NixOS. The directory
`/var/lib/sops-nix` is root-owned with mode `0700`. Each identity is a
root-owned `0600` file outside the Nix store.

| File | Consumer | Decrypts |
| --- | --- | --- |
| `armada.agekey` | sops-nix | `hosts/armada/secrets.yaml` |
| `flux.agekey` | Flux bootstrap → `flux-system/sops-age` | `hosts/armada/cluster/apps/**/secrets.yaml`, including the top-level file |

On a replacement host, use `age-keygen -pq -o` to generate each missing
identity separately. Update the corresponding public recipients, run
`sops updatekeys --yes` and then `sops rotate -i` on each affected file
with the personal identity available. Verify decryption before deploying.
Never commit private identities or decrypted manifests.

The K3s admin kubeconfig is root-only. On Armada use `sudo k3s kubectl`.
On your laptop use `just get-kubeconfig-armada` in the dev shell to
refresh the private local copy over Tailscale.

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
