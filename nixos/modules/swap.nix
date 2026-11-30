{ config, lib, ... }:
let
  cfg = config.my.swap;
in
{
  options.my.swap = with lib; {
    enable = mkEnableOption "Swap";
    mode = mkOption {
      type = types.enum [
        "zram"
        "zswap"
      ];
      default = "zram";
      description = "Swap backend to use: compressed in-RAM zram (default) or disk swapfile backed by zswap.";
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        boot.kernel.sysctl = {
          "vm.page-cluster" = 0;
          "vm.watermark_boost_factor" = 0;
          "vm.watermark_scale_factor" = 125;
          # Prevent multi-GB writeback storms (especially on Btrfs + LUKS).
          "vm.dirty_background_bytes" = 64 * 1024 * 1024;
          "vm.dirty_bytes" = 256 * 1024 * 1024;
        };
      }

      (lib.mkIf (cfg.mode == "zram") {
        zramSwap = {
          enable = true;
          algorithm = "zstd";
          memoryPercent = 100;
        };

        boot.kernel.sysctl = {
          "vm.swappiness" = 180;
        };
      })

      (lib.mkIf (cfg.mode == "zswap") {
        swapDevices = [
          {
            device = "/var/lib/swapfile";
            size = 32 * 1024;
            options = [ "discard" ];
          }
        ];

        boot.kernel.sysctl = {
          "vm.swappiness" = 60;
        };

        boot.kernelParams = [
          "zswap.enabled=1" # enables zswap
          "zswap.compressor=zstd" # compression algorithm
          "zswap.max_pool_percent=20" # maximum percentage of RAM that zswap is allowed to use
          "zswap.shrinker_enabled=1" # whether to shrink the pool proactively on high memory pressure
        ];
      })
    ]
  );
}
