{ config, lib, ... }:
let
  cfg = config.my;
in
{
  options.my = with lib; {
    direnv.enable = mkEnableOption "direnv";
  };

  config = lib.mkIf cfg.direnv.enable {
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      # Keep layout lookup read-only. nix-direnv compares watched files against
      # the cached profile's mtime before refreshing GC roots on cache hits.
      stdlib = ''
        : "''${XDG_CACHE_HOME:="''${HOME}/.cache"}"
        direnv_layout_dir() {
          local hash name
          hash="$(sha1sum - <<< "$PWD" | head -c40)"
          name="''${PWD##*/}"
          name="''${name//[^a-zA-Z0-9._-]/-}"
          printf '%s\n' "''${XDG_CACHE_HOME}/direnv/layouts/''${hash}-''${name}"
        }
      '';
    };

    systemd.user.tmpfiles.rules = [
      "d %C/direnv/layouts 0755 - - bcmBM:7d"
    ];

    programs.fish.functions = {
      flakify = ''
        if not test -e flake.nix
          nix flake new -t github:nix-community/nix-direnv .
        else if not test -e .envrc
          echo "use flake" > .envrc
          direnv allow
        end
      '';
    };
  };
}
