# Managed Tailscale

This stack manages the full tailnet policy and MagicDNS. It uses the tailnet
owning the OAuth client and the OCI state key `tailscale/terraform.tfstate`.
The policy and DNS preferences have already been imported.

## Local setup

Use Terraform 1.11+ and the existing `../backend.conf`. Set these variables
in Git-ignored files in this directory.

- `terraform.tfvars` — `tailnet_owner` is the owner's exact Tailscale login.
- `secrets.auto.tfvars` (mode `0600`) — `tailscale_oauth_client_id` and
  `tailscale_oauth_client_secret` come from a Tailscale OAuth credential.
  Its [scopes](https://tailscale.com/docs/reference/trust-credentials) are
  `policy_file`, `devices:core:read`, `devices:posture_attributes` and `dns`.

```sh
terraform init -backend-config=../backend.conf
terraform plan
terraform apply
```

## Access

Sign in on personal devices as the owner and leave them untagged. Assign
each server its matching tag. The owner can reach these TCP ports.

| Tag | Ports |
| --- | --- |
| `tag:armada` | 22 (OpenSSH), 443 (HTTPS), 6443 (K3s), 25565 (Minecraft) |
| `tag:scoria` | 22 (OpenSSH), 443 (HTTPS) |

Scoria can reach Armada on TCP 443. This includes traffic forwarded from the
[home LAN and UniFi WireGuard](../../hosts/scoria/README.md). Armada sees
Scoria's identity for those requests. Applications still handle user login.
The tests in `policy.json.tftpl` check the allowed ports and direction.
Other users need explicit grants. This stack does not enroll machines,
change host firewalls, or route internet traffic. Verify private access
before removing any existing public routes.

## Server enrollment

Use the owner's interactive login once per server. The server keeps its
machine identity locally. No enrollment key is needed in Terraform or SOPS.
Do not publish the authorization links.

On Armada, use a new profile to preserve the existing Headscale profile.

```sh
sudo tailscale login --advertise-tags=tag:armada --accept-dns=false --accept-routes=false
```

On Scoria, install the [stable Ubuntu package](https://pkgs.tailscale.com/stable/)
and join with its own tag.

```sh
sudo tailscale up --advertise-tags=tag:scoria --accept-dns=false --accept-routes=false
```

Check `tailscale status` and `sudo tailscale switch --list` before switching
profiles. If Armada needs to return to Headscale, run
`sudo tailscale switch <old-profile-id>` while the old controller is available.
