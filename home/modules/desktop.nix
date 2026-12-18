{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.my.niri.enable = lib.mkEnableOption "niri";

  config = lib.mkIf config.my.niri.enable {
    my.dotfile.niri.mut = true;
    my.dotfile.DankMaterialShell.mut = true;

    programs.dank-material-shell = {
      enable = true;
      systemd.enable = true;
      enableCalendarEvents = false; # Dux Calendar supplies events instead of khal.
    };

    # Protect the shell from memory pressure alongside Niri.
    systemd.user.services.dms.Service.Slice = "session.slice";

    xdg.configFile."dsearch/config.toml".source = (pkgs.formats.toml { }).generate "dsearch.toml" {
      http_enabled = false;
      index_all_files = true;
      index_paths =
        map
          (dir: {
            path = "${config.home.homeDirectory}/${dir}";
            max_depth = 6;
            exclude_hidden = true;
            merge_default_exclude_dirs = true;
            exclude_dirs = [
              "node_modules"
              "target"
              "build"
              "dist"
              "out"
              "vendor"
              "result"
              "__pycache__"
              "venv"
            ];
            extract_exif = dir == "Pictures";
          })
          [
            "Documents"
            "Downloads"
            "Pictures"
            "dev"
            "work"
          ];
    };

    home.packages = [ pkgs.seafile-client ];

    # Cursor theme
    home.file.".icons/default".source =
      "${pkgs.catppuccin-cursors.macchiatoSky}/share/icons/catppuccin-macchiato-sky-cursors"; # "${pkgs.vanilla-dmz}/share/icons/Vanilla-DMZ";

    # face
    home.file.".face".source = ../src/face.png;

    # auto mount disks
    services.udiskie.enable = true;
    # bt media control
    services.mpris-proxy.enable = true;

    # dark theme
    dconf = {
      enable = true;
      settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
        };
      };
    };

    gtk.gtk4 = {
      enable = true;
      theme = {
        name = "Adwaita-dark";
        package = pkgs.gnome-themes-extra;
      };
    };
  };
}
