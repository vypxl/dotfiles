{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my;
in
{
  options.my = with lib; {
    syncthing.enable = mkEnableOption "syncthing";
  };

  config = lib.mkIf cfg.syncthing.enable {
    # Use unstable until nixos-26.11 fixes the qtutilities patch hash.
    home.packages = [ pkgs.unstable.syncthingtray-minimal ];
    services.syncthing = {
      enable = true;
    };
  };
}
