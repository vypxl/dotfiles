# Terraform (OCI)

Manages the Oracle Cloud infrastructure for `armada` and `x86-server-0`.
The [Cloudflare](cloudflare/README.md), [Tailscale](tailscale/README.md)
and [Armada application](armada/README.md) stacks each use a separate
state key in the same bucket.

## Armada access

Use `ssh thomas@armada.meyleh.me` over Tailscale. From the repo root,
`just get-kubeconfig-armada` refreshes the private kubeconfig used by Flux
CLI and the Cloudflare stack. K3s presents a certificate for `armada`.

The shared subnet keeps its ICMP rules and stateful egress. Each VM has
its own OCI network security group. Armada has no public TCP or UDP ports
by default. Use `mc.meyleh.me:25565` over Tailscale. Keep application ports
out of the subnet security list because it grants access to both VMs.

## Emergency SSH if Tailscale is down

Use the OCI Terraform root from a trusted machine with this checkout,
the ignored `terraform.tfvars` and `backend.conf`, and access to Oracle
sign-in and MFA. Keep those available independently of Armada. Neither
the provider nor the state bucket requires Kubernetes or Tailscale.

From the repository root, enter the Nix dev shell if needed. Replace
`192.0.2.1` with your current public IPv4, without a CIDR suffix.

```sh
cd terraform
oci session authenticate --region eu-zurich-1 --profile-name DEFAULT
terraform init -backend-config=backend.conf
terraform apply -target=oci_core_network_security_group_security_rule.armada_emergency_ssh \
  -var='armada_emergency_ssh_ipv4=192.0.2.1'
ssh -4 -o ControlPath=none -o HostKeyAlias=armada.meyleh.me thomas@132.226.219.217
```

Confirm the plan adds only the SSH rule for your /32. The IP above is
Armada's reserved public address. Verify the SSH host key against the
known private host. This requires a working SSH daemon and your SSH key.

**The exception stays open until removed.** After testing a fresh private
connection, run the following from `terraform/` and confirm only the
emergency rule is removed. Never save the override in a tfvars file.

```sh
terraform apply -target=oci_core_network_security_group_security_rule.armada_emergency_ssh
terraform plan
```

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
