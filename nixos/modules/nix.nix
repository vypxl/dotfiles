{ config, lib, ... }:
let
  cfg = config.my;
in
{
  options.my = with lib; {
    nix.enable = mkEnableOption "nix";
  };

  config = lib.mkIf cfg.nix.enable {
    nixpkgs.config.allowUnfree = true;
    nixpkgs.config.android_sdk.accept_license = true;
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    nix.settings.trusted-users = [ "@wheel" ];
    nix.settings.http-connections = 50;
    nix.settings.max-substitution-jobs = 32;
    nix.settings.download-buffer-size = 256 * 1024 * 1024;

    # Keep Nix builds fast when idle, but deprioritize them so they don't starve interactive sessions.
    nix.daemonCPUSchedPolicy = "batch";
    nix.daemonIOSchedClass = "idle";
    systemd.services.nix-daemon.serviceConfig = {
      Nice = 15;
      CPUWeight = 20;
      IOWeight = 20;
      MemoryHigh = "75%";
    };

    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    systemd.services.nix-gc.serviceConfig = {
      Nice = 19;
      CPUSchedulingPolicy = "idle";
      IOSchedulingClass = "idle";
      CPUWeight = 10;
      IOWeight = 10;
    };
  };
}
