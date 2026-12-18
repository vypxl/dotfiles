{ config, lib, ... }:
let
  cfg = config.my;
  username = "thomas";
in
{
  options.my = with lib; {
    gdm.enable = mkEnableOption "gdm";
    gdm.autologin = mkEnableOption "Auto Login";
  };

  config = lib.mkIf cfg.gdm.enable {
    services.displayManager.autoLogin = lib.mkIf cfg.gdm.autologin {
      enable = true;
      user = username;
    };

    services.displayManager.gdm = {
      enable = true;
      banner = "Welcome to NixOS!";
      autoSuspend = false;
    };

    # see https://nixos.wiki/wiki/GNOME#automatic-login
    systemd.services = lib.mkIf cfg.gdm.autologin {
      "getty@tty1".enable = false;
      "autovt@tty1".enable = false;
    };
  };
}
