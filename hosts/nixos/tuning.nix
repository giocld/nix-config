# System-level tuning: kernel scheduling and memory/CPU reclaim only.

{ lib, pkgs, ... }:

{
  boot.kernel.sysctl = {
    # zram is the only swap; at the default 60 the kernel treats it as a last
    # resort and leaves half of it empty while RAM pressure builds.
    "vm.swappiness" = 150;

    # zram decompresses 4K pages itself; page-cluster=3 read-aheads 8 pages (32K).
    "vm.page-cluster" = 0;

    # Defaults let one allocation spike trigger a reclaim burst.
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;

    # Bound dirty cache so a big copy can't dirty 20% of RAM and stall.
    "vm.dirty_background_bytes" = 134217728; # 128M
    "vm.dirty_bytes" = 536870912; # 512M

    # Proton/Steam titles mmap aggressively; 65530 is often too low.
    "vm.max_map_count" = 1048576;

    # Don't autogroup tasks by session (CachyOS default).
    "kernel.sched_autogroup_enabled" = 0;

    # ~0.3-1% CPU and idle wakeups for nothing, but it is also the hard-lockup
    # detector: set back to 1 while chasing the s2idle freeze.
    "kernel.nmi_watchdog" = 0;

    # Better wifi bufferbloat than fq_codel+cubic; tcp_bbr needs loading below.
    "net.core.default_qdisc" = "cake";
    "net.ipv4.tcp_congestion_control" = "bbr";
  };

  boot.kernelModules = [ "tcp_bbr" ];

  # /tmp at 50% of RAM can push page cache and zram out.
  boot.tmp.tmpfsSize = "25%";

  # Rebuilds at normal priority starve the desktop; batch keeps them
  # preemptible but deferential.
  nix.daemonCPUSchedPolicy = "batch";

  # Latency-aware sched_ext scheduler tuned for AMD APUs. Escape hatch:
  # `systemctl stop scx_loader` reverts to EEVDF with no reboot.
  services.scx-loader = {
    enable = true;
    schedsPackages = [ pkgs.scx.rustscheds ];
    config = {
      default_sched = "scx_lavd";
      default_mode = "Auto";
      # Follow the active power profile (Watt) instead of guessing from load.
      scheds.scx_lavd.auto_mode = [
        "--autopower"
        "--pinned-slice-us"
        "500"
      ];
    };
  };

  # CachyOS' ananicy ruleset sets per-process nice/ionice/sched policy at exec.
  # apply_cgroup stays off: it fights systemd accounting and the cgroup cap below.
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
    settings = {
      apply_cgroup = false;
      cgroup_load = false;
      # CachyOS promotes Hyprland to SCHED_RR, which bypasses sched_ext entirely,
      # and Xwayland to nice -12. Keep the nice/ionice part only.
      apply_sched = false;
      # Module default writes /sys/fs/cgroup/cgroup.procs, which cgroup v2
      # rejects with EINVAL: 32 startup errors for zero benefit.
      cgroup_realtime_workaround = lib.mkForce false;
    };
  };

  # Disabled: every NVMe queue IRQ is already pinned 1:1 and rejects affinity
  # writes, so it manages 0 IRQs and only logs errors.
  services.irqbalance.enable = false;

  # Disabled: it ratcheted tcp_rmem max 33M->52M and wmem 4M->16M (+25% per
  # iteration, unbounded) in 40s for no wifi gain.
  services.bpftune.enable = false;

  # Default MaxRAMPercentage=25 of physical RAM is a 3.7G heap ceiling; cap it
  # at the cgroup instead (60% of 1G).
  systemd.services.suwayomi-server = {
    serviceConfig = {
      MemoryHigh = "850M";
      MemoryMax = "1G";
    };
    environment.JAVA_TOOL_OPTIONS =
      "-XX:MaxRAMPercentage=60 -XX:+ExitOnOutOfMemoryError";
  };
}
