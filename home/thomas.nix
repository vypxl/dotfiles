{
  config,
  lib,
  pkgs,
  kache,
  ...
}:
let
  kachePackage = kache.packages.${pkgs.stdenv.hostPlatform.system}.default;
  pruneNixResults = pkgs.writeShellApplication {
    name = "prune-nix-results";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      cutoff=$(( $(date +%s) - 14 * 86400 ))
      home_dir="''${HOME%/}"

      shopt -s nullglob
      for root in /nix/var/nix/gcroots/auto/*; do
        target="$(readlink "$root" 2>/dev/null || true)"
        case "$target" in
          "$home_dir/dev/"*|"$home_dir/work/"*) ;;
          *) continue ;;
        esac
        [[ "$target" != */.direnv/* ]] || continue
        [[ -L "$target" ]] || continue
        base="''${target##*/}"
        [[ "$base" == "result" || "$base" == result-* ]] || continue
        store_target="$(readlink "$target" 2>/dev/null || true)"
        [[ "$store_target" == /nix/store/* ]] || continue
        mtime="$(stat -c %Y "$target" 2>/dev/null)" || continue
        if (( mtime < cutoff )); then
          rm -f -- "$target"
        fi
      done
    '';
  };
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

  # Prune orphaned Cargo worktree build caches after 14 days of inactivity
  # (kept COW so Btrfs compress=zstd:1 compresses build artifacts).
  systemd.user.tmpfiles.rules = [
    "d %C/cargo-build 0755 - - bcmBM:14d"
  ];

  # Auto-expire forgotten `nix build` result symlinks under ~/dev and ~/work after 14 days.
  systemd.user.services.prune-nix-results = {
    Unit.Description = "Remove expired Nix build result symlinks under ~/dev and ~/work";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe pruneNixResults;
    };
  };

  systemd.user.timers.prune-nix-results = {
    Unit.Description = "Daily pruning of expired Nix build result symlinks";
    Timer = {
      OnCalendar = "daily";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };

  home.stateVersion = "24.11";
}
