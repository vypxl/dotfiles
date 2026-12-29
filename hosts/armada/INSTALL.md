# armada — Installation Guide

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
4. Copy the **Client ID** and **Client Secret** (the secret is shown only once)
5. Save into `sops hosts/armada/cluster/apps/auth/secrets.yaml`

## Headlamp & Pocket ID

In the Pocket ID admin UI:

1. Create a `admin` group and add users allowed to administer the cluster.
2. Go to **OIDC Clients** and create or edit the `Kubernetes / Headlamp` client.
3. Use:
   - **Name:** `Kubernetes / Headlamp`
   - **Callback URL:** `https://headlamp.lab.vypxl.io/oidc-callback`
   - **PKCE:** enabled
   - **Allowed User Groups:** `admin`
   - **Client ID:** `kubernetes`
4. Save, then generate a **Client Secret**.
5. Save the **Client Secret** as `OIDC_CLIENT_SECRET` in `sops hosts/armada/cluster/apps/secrets.yaml`.
6. Make sure every user in the `admin` group has their **email marked as verified** in Pocket ID.
