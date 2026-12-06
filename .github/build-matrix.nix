flake:
let
  lib = flake.inputs.nixpkgs.lib;
  runners = {
    x86_64-linux = "ubuntu-24.04";
    aarch64-linux = "ubuntu-24.04-arm";
  };

  target = path: drv: {
    attribute = lib.showAttrPath path;
    runner =
      runners.${drv.system}
        or (throw "No CI runner configured for ${drv.system} (${lib.showAttrPath path})");
  };

  perSystem =
    group:
    lib.concatLists (
      lib.mapAttrsToList (
        system: outputs:
        lib.mapAttrsToList (
          name:
          target [
            group
            system
            name
          ]
        ) outputs
      ) (flake.${group} or { })
    );
in
{
  include =
    lib.mapAttrsToList (
      name: host:
      target [
        "nixosConfigurations"
        name
        "config"
        "system"
        "build"
        "toplevel"
      ] host.config.system.build.toplevel
    ) (flake.nixosConfigurations or { })
    ++ lib.concatMap perSystem [
      "devShells"
      "packages"
      "checks"
    ]
    ++ lib.mapAttrsToList (
      system:
      target [
        "formatter"
        system
      ]
    ) (flake.formatter or { });
}
