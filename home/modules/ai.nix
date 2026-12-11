{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.ai;
in
{
  options.my.ai = with lib; {
    enable = mkEnableOption "AI tools and coding agents";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      bubblewrap
      llm-agents.antigravity-cli
      unstable.aichat
      unstable.code-cursor
      llm-agents.cursor-agent
      llm-agents.chatgpt
      llm-agents.codex
      llm-agents.opencode2
      llm-agents.opencode2-desktop
      llm-agents.orca
      (google-antigravity-no-fhs.override {
        useUserProfile = false;
      })
    ];

    # Prune Cursor's unbounded sandbox build caches (Cargo/npm/uv/yarn) quickly
    systemd.user.tmpfiles.rules = [
      "e /tmp/cursor-sandbox-cache - - - bcmBM:1d"
    ];

    # Allow sandboxed Cursor agents to use the shared NOCOW Cargo build dir and kache cache.
    home.file.".cursor/sandbox.json".source =
      (pkgs.formats.json { }).generate "cursor-sandbox.json" {
        additionalReadwritePaths = [
          "${config.xdg.cacheHome}/cargo-build"
          "${config.xdg.cacheHome}/kache"
        ];
      };
  };
}
