{ config, lib, ... }:
let
  cfg = config.my.performance;
in
{
  options.my.performance = with lib; {
    enable = mkEnableOption "desktop performance and responsiveness tuning";
  };

  config = lib.mkIf cfg.enable {
    # Keep compositor, shell, and audio responsive and out of swap under heavy load.
    systemd.user.slices.session.sliceConfig = {
      CPUWeight = 200;
      IOWeight = 200;
      MemoryMin = "512M";
    };

    # Latency-aware BPF CPU scheduler (prioritizes interactive tasks over batch builds).
    services.scx-loader = {
      enable = true;
      config.default_sched = "scx_lavd";
    };

    # Keep NVMe on the default "none" scheduler (kyber throttles dm-crypt/Btrfs write queues too hard).
    services.udev.extraRules = ''
      ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="none"
    '';

    # Two-layer OOM defense:
    # 1. earlyoom responds quickly (<1s) and kills the single worst child process before whole sessions die.
    # 2. systemd-oomd acts as a PSI-based safety net if sustained reclaim thrashing occurs without tripping earlyoom.
    systemd.oomd.enable = true;
    systemd.user.slices.app.sliceConfig = {
      ManagedOOMMemoryPressure = "kill";
      ManagedOOMMemoryPressureLimit = "60%";
    };
    systemd.user.slices.background.sliceConfig = {
      ManagedOOMMemoryPressure = "kill";
      ManagedOOMMemoryPressureLimit = "60%";
    };

    services.earlyoom = {
      enable = true;
      enableNotifications = true;
      freeMemThreshold = 8;
      freeMemKillThreshold = 5;
      freeSwapThreshold = 15;
      freeSwapKillThreshold = 10;
      extraArgs = [
        "--prefer"
        "(next-server|^node$|rust-lld|rustc|rust-analyzer|vtsls|tsgo|tsserver|cc1plus|ld\\.lld|clang|cargo)"
        "--avoid"
        "(niri|Hyprland|dms|quickshell|cursor|kitty|pipewire|wireplumber|systemd)"
      ];
    };
  };
}
