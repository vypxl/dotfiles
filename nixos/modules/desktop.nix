{
  config,
  lib,
  pkgs,
  dux-files,
  ...
}:
let
  cfg = config.my;
in
{
  options.my.niri.enable = lib.mkEnableOption "niri";

  config = lib.mkIf cfg.niri.enable {
    programs.niri = {
      enable = true;
      useNautilus = false;
    };

    programs.dux-files = {
      enable = true;
      package = dux-files.packages.${pkgs.stdenv.hostPlatform.system}.default;
      systemd.enable = true;
      portal.enable = true;
    };
    # Niri defaults to GTK when useNautilus is off. Keep GTK as a fallback.
    xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [
      "dfiles"
      "gtk"
    ];

    programs.dux-calendar = {
      enable = true;
      systemd.enable = true;
    };
    programs.dux-search.enable = true;

    environment.sessionVariables.NIXOS_OZONE_WL = "1";

    fonts.packages = with pkgs; [
      texlivePackages.xcharter.tex
      literata
      noto-fonts
      noto-fonts-color-emoji
      fira-code
      fira-code-symbols
      nerd-fonts.fira-code
      lxgw-wenkai
      noto-fonts-cjk-sans-static
      noto-fonts-cjk-serif-static
    ];

    services.fwupd.enable = true;
    services.gvfs.enable = true; # MTP and other desktop mounts
    services.udisks2.enable = true;
    services.upower.enable = true;

    # For some reason, gparted needs to be a system package
    # Otherwise we can't run it via polkit
    environment.systemPackages = [
      pkgs.gparted
      pkgs.xwayland-satellite
    ];
  };
}
