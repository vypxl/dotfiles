# Terraform (OCI)

Manages the Oracle Cloud infrastructure for `armada` and `x86-server-0`.
The [Cloudflare](cloudflare/README.md) and [Tailscale](tailscale/README.md)
stacks each use a separate state key in the same bucket.

## Setup on a new machine

1. `oci session authenticate` — browser login, creates `~/.oci/config`
2. Create `terraform.tfvars` with `region`, `compartment_ocid` (see `variables.tf`)
3. Create `backend.conf` with `access_key` and `secret_key` (OCI Customer Secret Key)
4. `terraform init -backend-config=backend.conf`

## OCI S3 quirks

State is stored in OCI Object Storage through its S3-compatible API.

- `use_path_style = true` matches the configured namespace-specific endpoint. OCI uses a separate endpoint for virtual-hosted requests.
- The backend signs requests with `us-east-1` and selects the Zurich bucket through the endpoint URL.
- The `skip_*` options bypass AWS-specific region, credential, account and instance metadata checks.


## OCI provider auth

Uses `SecurityToken` auth (browser-based session via `oci session authenticate`).
Tokens last 1 hour, refresh with `oci session refresh` (up to 24h).
