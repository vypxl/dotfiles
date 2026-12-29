host := `hostname`

apply:
  nixos-rebuild switch --sudo --flake '.#{{host}}'

boot:
  nixos-rebuild boot --sudo --flake '.#{{host}}'

new which name:
  cp _module_template.nix {{which}}/modules/{{name}}.nix

eval:
  nix eval .#nixosConfigurations.{{host}}.config.system.build.toplevel

build:
  nix build .#nixosConfigurations.{{host}}.config.system.build.toplevel

# OCI / Terraform
oci-login:
  oci session authenticate

oci-refresh:
  oci session refresh

tf-init:
  cd terraform && terraform init

tf-plan:
  cd terraform && terraform plan

tf-apply:
  cd terraform && terraform apply

get-kubeconfig-armada:
  #!/usr/bin/env bash
  set -euo pipefail
  umask 077
  tmp=$(mktemp .kubectl.yaml.XXXXXXXX)
  trap 'rm -f -- "$tmp"' EXIT
  ssh thomas@armada.meyleh.me sudo -n cat /etc/rancher/k3s/k3s.yaml \
    | sed 's|server: https://127\.0\.0\.1:6443|server: https://armada.meyleh.me:6443\n    tls-server-name: armada|' > "$tmp"
  grep -Fq 'server: https://armada.meyleh.me:6443' "$tmp"
  kubectl --kubeconfig="$tmp" --request-timeout=10s get --raw=/readyz >/dev/null
  mv -fT -- "$tmp" .kubectl.yaml
