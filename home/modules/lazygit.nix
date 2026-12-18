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
    lazygit.enable = mkEnableOption "lazygit";
  };

  config = lib.mkIf cfg.lazygit.enable {
    home.packages = [ pkgs.difftastic ];
    programs.lazygit = {
      enable = true;
      settings.git.diffRenderers = [
        {
          type = "extDiff";
          command = "difft --color=always --background={{colorScheme}} --context={{diffContext}}";
        }
        { command = "delta --dark --paging=never"; }
      ];
    };
  };
}
