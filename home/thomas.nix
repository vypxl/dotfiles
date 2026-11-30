{
  config,
  pkgs,
  kache,
  ...
}:
let
  kachePackage = kache.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  imports = [ ./default.nix ];

  my.bundle.desktop.enable = true;
  my.niri.enable = true;
  my.android.enable = true;

  home.packages = [
    kachePackage
    pkgs.mold
  ];
  home.file.".cargo/config.toml".text = ''
    [build]
    rustc-wrapper = "${kachePackage}/bin/kache"
    build-dir = "${config.xdg.cacheHome}/cargo-build/{workspace-path-hash}"

    [target.x86_64-unknown-linux-gnu]
    rustflags = ["-C", "link-arg=-fuse-ld=mold", "-C", "link-arg=-B${pkgs.mold}/bin"]
  '';

  # Store Cargo intermediate build artifacts in a Btrfs NOCOW (+C) directory
  # and prune orphaned worktree caches after 14 days of inactivity.
  systemd.user.tmpfiles.rules = [
    "d %C/cargo-build 0755 - - bcmBM:14d"
    "h %C/cargo-build - - - - +C"
  ];

  home.stateVersion = "24.11";
}
