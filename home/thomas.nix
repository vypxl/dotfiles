{ pkgs, kache, ... }:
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

    [target.x86_64-unknown-linux-gnu]
    rustflags = ["-C", "link-arg=-fuse-ld=mold", "-C", "link-arg=-B${pkgs.mold}/bin"]
  '';

  home.stateVersion = "24.11";
}
