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
