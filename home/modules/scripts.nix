{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my;
  secret = pkgs.writeShellScriptBin "secret" ''
    #!${pkgs.bash}/bin/bash
    set -euo pipefail

    SECRET_TOOL=${pkgs.libsecret}/bin/secret-tool
    ZENITY=${pkgs.zenity}/bin/zenity
    SERVICE="secret-cli"

    usage() {
      cat <<-EOF
    secret: a simple secret cli based on secret-tool

    Usage:
      secret set <key>    # read secret from stdin
      secret get <key>    # retrieve secret value
      secret init <key>   # get secret and set if not already set
      secret rm <keys>    # remove secret from keyring
      secret ls           # list all secrets (keys only)

      secret wrap <keys> <cmd> [args]  # export the given secrets as env vars and run the command

    Notes:
      - commands that accept multiple keys (rm, wrap) accept a comma separated list of keys
    EOF
      exit 2
    }

    cmd="''${1:-}"
    key="''${2:-}"

    [[ -n "$cmd" ]] || usage

    store() {
      key="$1"
      "$SECRET_TOOL" store --label="secret $key" service "$SERVICE" account "$key"
    }

    lookup() {
      key="$1"
      "$SECRET_TOOL" lookup service "$SERVICE" account "$key"
    }

    # like store, but falls back to zenity if stdin is not a tty
    init() {
      key="$1"
      # if stdin is a tty, prompt for the secret
      # otherwise, prompt using zenity
      if [[ -t 0 ]]; then
        echo "Secret '$key' is not set, enter it now:" >&2
        store "$key"
      else
        "$ZENITY" --password --title="Secret '$key'" 2>/dev/null | store "$key"
      fi
    }

    split() {
      local input="$1"
      local -n dest="$2"
      IFS=',' read -ra dest <<< "$input"
    }

    case "$cmd" in
      set|store|s)
        [[ -n "$key" ]] || usage
        store "$key"
        ;;
      get|lookup|l|g)
        [[ -n "$key" ]] || usage
        lookup "$key"
        ;;
      init)
        [[ -n "$key" ]] || usage
        sec=$(lookup "$key" || true)
        if [[ -n "$sec" ]]; then
          echo "$sec"
        else
          init "$key"
          lookup "$key"
        fi
        ;;
      delete|drop|rm)
        [[ -n "$key" ]] || usage
        split "$key" keys
        for k in "''${keys[@]}"; do
          "$SECRET_TOOL" clear service "$SERVICE" account "$k"
        done
        ;;
      wrap)
        [[ -n "$key" ]] || usage
        [[ -n "$3" ]] || usage
        split "$key" keys
        for k in "''${keys[@]}"; do
          lookup "$k" >/dev/null 2>&1 || init "$k"
          export "$k"=$(lookup "$k")
        done
        exec "$3" "''${@:4}"
        ;;
      list|ls)
        "$SECRET_TOOL" search service "$SERVICE" --all 2>&1 | awk '/^attribute\.account/ {print $3}'
        ;;
      *)
        echo "unknown command: $cmd" >&2
        usage
        ;;
    esac
  '';

  git-compact-status = pkgs.writeShellScriptBin "git-compact-status" ''
    # Zellij only needs the flags. Fish also reads the branch on the first line.
    git --no-optional-locks status --porcelain=v2 --branch --show-stash 2>/dev/null |
      ${pkgs.gawk}/bin/awk -v mode="$1" '
        /^# branch.head / { branch = ($3 == "(detached)" ? "HEAD" : $3) }
        /^# branch.ab /   { if ($3 != "+0") ahead = "↑"; if ($4 != "-0") behind = "↓" }
        /^# stash /       { stash = "$" }
        /^[12u] / {
          if (substr($2, 1, 1) != ".") staged = "+"
          if (substr($2, 2, 1) != ".") modified = "!"
        }
        /^\? / { untracked = "?" }
        END {
          if (mode == "--branch" && branch != "") print branch
          printf "%s", stash modified staged untracked ahead behind
        }
      '
  '';
in
{
  options.my = with lib; {
    scripts.enable = mkEnableOption "scripts";
  };

  config = lib.mkIf cfg.scripts.enable {
    home.packages = [
      git-compact-status
      secret
    ];
  };
}
