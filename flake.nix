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
    llm-agents.url = "github:numtide/llm-agents.nix";
    antigravity-nix.url = "github:jacopone/antigravity-nix";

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
      home-manager,
      nixpkgs,
      nixpkgs-unstable,
      flake-utils,
      nix-index-database,
      dankMaterialShell,
      llm-agents,
      antigravity-nix,
      ...
    }@attrs:
    let
      overlayFor = system: _final: _prev: {
        unstable = import nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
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
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = attrs;
          modules = [
            {
              nixpkgs.overlays = [
                (overlayFor system)
                antigravity-nix.overlays.default
              ];
            }
            nix-index-database.nixosModules.nix-index
            ./hosts/${hostname}/configuration.nix
            home-manager.nixosModules.default
            {
              home-manager.extraSpecialArgs = { inherit hostname dankMaterialShell; };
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
      };
    }
    // flake-utils.lib.eachSystem [ "x86_64-linux" ] (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.just
            pkgs.nixfmt
          ];
        };
      }
    );
}
