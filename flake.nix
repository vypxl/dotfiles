{
  nixConfig = {
    extra-substituters = [
      "https://cache.numtide.com"
      "https://vypxl-dots.cachix.org"
    ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "vypxl-dots.cachix.org-1:fgcv63x7FCH79dFRGX8RlV754fqbCwD9XIMbyuZoiIQ="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    flake-utils.url = "github:numtide/flake-utils";
    kache.url = "github:kunobi-ninja/kache/v2.5.0";
    llm-agents.url = "github:numtide/llm-agents.nix";
    antigravity-nix.url = "github:jacopone/antigravity-nix";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    dankMaterialShell = {
      url = "github:duxlabs-dev/dux-shell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dux-files = {
      url = "github:duxlabs-dev/dux-files/v2.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.dux-qt-runtime.follows = "dankMaterialShell/dux-qt-runtime";
      inputs.dank-qml-common.follows = "dankMaterialShell/dank-qml-common";
    };
  };

  outputs =
    {
      self,
      home-manager,
      nixpkgs,
      nixpkgs-unstable,
      flake-utils,
      nix-index-database,
      sops-nix,
      disko,
      dankMaterialShell,
      kache,
      llm-agents,
      antigravity-nix,
      ...
    }@attrs:
    let
      overlayFor = system: final: prev: {
        unstable = import nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
          config.android_sdk.accept_license = true;
        };
        llm-agents =
          (import llm-agents.inputs.nixpkgs {
            inherit system;
            overlays = [ llm-agents.overlays.shared-nixpkgs ];
            config.allowUnfree = true;
          }).llm-agents;
      };
      machine =
        {
          hostname,
          username ? "thomas",
          system ? "x86_64-linux",
          withHome ? true,
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = attrs;
          modules = [
            { nixpkgs.overlays = [ (overlayFor system) antigravity-nix.overlays.default ]; }
            nix-index-database.nixosModules.nix-index
            sops-nix.nixosModules.sops
            disko.nixosModules.disko
            ./hosts/${hostname}/configuration.nix
          ]
          ++ nixpkgs.lib.optionals withHome [
            home-manager.nixosModules.default
            {
              home-manager.extraSpecialArgs = { inherit hostname dankMaterialShell kache; };
              home-manager.backupFileExtension = "hmbak";
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users."${username}" = import ./home/${username}.nix;
            }
          ];
        };
    in
    {
      nixosConfigurations = {
        stone = machine { hostname = "stone"; };
        slate = machine { hostname = "slate"; };
        zephyr = machine { hostname = "zephyr"; };
        armada = machine {
          hostname = "armada";
          system = "aarch64-linux";
          withHome = false;
        };
      };
    }
    // flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ (overlayFor system) ];
          config.allowUnfree = true;
        };
        get-age-key = pkgs.writeShellScriptBin "get-age-key" ''
          set -euo pipefail

          SSH_KEY="''$HOME/.ssh/id_ed25519"
          SECRET_LABEL="SOPS Age Key"
          ATTR_KEY="application"
          ATTR_VAL="sops-age-key"

          # Attempt lookup
          AGE_KEY=$(secret-tool lookup "$ATTR_KEY" "$ATTR_VAL" 2>/dev/null || true)

          if [ -z "$AGE_KEY" ]; then
              echo "Age key not saved. Enter SSH key passphrase: " >&2
              read -s SSH_TO_AGE_PASSPHRASE
              export SSH_TO_AGE_PASSPHRASE
              if ! AGE_KEY=$(ssh-to-age -private-key -i "$SSH_KEY"); then
                  echo "Error: Failed to convert SSH key." >&2
                  exit 1
              fi

              echo -n "$AGE_KEY" | secret-tool store --label="$SECRET_LABEL" "$ATTR_KEY" "$ATTR_VAL"
          fi

          echo "$AGE_KEY"
        '';
      in
      {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            libsecret
            sops
            get-age-key
            ssh-to-age
            kubectl
            kubernetes-helm
            fluxcd
            k9s
            oci-cli
            terraform
          ];

          shellHook = ''
            export SOPS_AGE_KEY_CMD="get-age-key"
            export KUBECONFIG="$PWD/.kubectl.yaml"
          '';
        };
      }
    );
}
