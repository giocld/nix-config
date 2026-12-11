# System-level resource tuning: nothing here changes what programs run, only
# how the kernel schedules and reclaims memory/CPU. Measured live 2026-10-30.

{ lib, pkgs, ... }:

{
  boot.kernel.sysctl = {
    # zram *is* the swap here (no disk swap). At swappiness=60 the kernel treats
    # it as a last resort and leaves half of it empty while RAM pressure builds.
    "vm.swappiness" = 150;

    # zram decompresses 4K pages itself; page-cluster=3 read-aheads 8 pages (32K).
    "vm.page-cluster" = 0;

    # Default boost/watermarks let one allocation spike trigger a reclaim burst.
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;

    # Bound dirty cache so a big copy can't dirty 20% of RAM (3G) and stall.
    "vm.dirty_background_bytes" = 134217728; # 128M
    "vm.dirty_bytes" = 536870912; # 512M

    # Proton/Steam titles mmap aggressively; 65530 is often too low.
    "vm.max_map_count" = 1048576;

    # Don't autogroup tasks by session (CachyOS default).
    "kernel.sched_autogroup_enabled" = 0;

    # Periodic per-CPU interrupt, ~0.3-1% CPU + idle wakeups for nothing.
    # TRADEOFF: it is also the hard-lockup detector - set back to 1 while
    # chasing the s2idle freeze.
    "kernel.nmi_watchdog" = 0;

    # Better wifi bufferbloat than fq_codel+cubic; tcp_bbr needs loading below.
    "net.core.default_qdisc" = "cake";
    "net.ipv4.tcp_congestion_control" = "bbr";
  };

  boot.kernelModules = [ "tcp_bbr" ];

  # /tmp defaults to 50% of RAM (~7.7G) and can push page cache and zram out.
  boot.tmp.tmpfsSize = "25%";

  # Rebuilds run all 16 threads at normal priority and starve the desktop;
  # "batch" keeps them preemptible-but-deferential ("idle" if you prefer).
  nix.daemonCPUSchedPolicy = "batch";

  # sched_ext BPF scheduler, latency-criticality aware, tuned for AMD APUs.
  # Escape hatch: `systemctl stop scx_loader` reverts to EEVDF with no reboot.
  # Measured: -7% sustained throughput vs EEVDF/bpfland, better under load.
  services.scx-loader = {
    enable = true;
    # Ships nixpkgs' current scx (1.1.5); prebuilt on cache.nixos.org.
    schedsPackages = [ pkgs.scx.rustscheds ];
    config.default_sched = "scx_lavd";
  };

  # CachyOS' ananicy ruleset: per-process nice/ionice/sched policy at exec.
  # apply_cgroup stays off: it fights systemd accounting and the cgroup cap
  # below (a process lives in exactly one cgroup v2).
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
    settings = {
      apply_cgroup = false;
      cgroup_load = false;
      # CachyOS promotes Hyprland to SCHED_RR (RT bypasses sched_ext entirely)
      # and Xwayland to nice -12. Keep the nice/ionice part, drop that.
      apply_sched = false;
      # Module default true makes it write /sys/fs/cgroup/cgroup.procs, which
      # cgroup v2 rejects with EINVAL: 32 startup errors for zero benefit.
      cgroup_realtime_workaround = lib.mkForce false;
    };
  };

  # Disabled after measuring: every NVMe queue IRQ is already pinned 1:1 to a
  # CPU and rejects affinity writes, so it manages 0 IRQs and only logs 16
  # "now unmanaged" errors. Re-enable if you add a NIC with unpinned queues.
  services.irqbalance.enable = false;

  # Disabled after measuring: it ratcheted tcp_rmem max 33M->52M and wmem
  # 4M->16M (+25%/iteration, unbounded) in 40s for no wifi gain. Re-enable via
  # services.bpftune.enable = true if you want to babysit it.
  services.bpftune.enable = false;

  # Only always-on JVM: default MaxRAMPercentage=25 of *physical* RAM = a 3.7G
  # heap ceiling. Capped at the cgroup, so jinfo now reports MaxHeapSize 616M
  # (60% of 1G); observed working set 581M current / 622M peak.
  systemd.services.suwayomi-server = {
    serviceConfig = {
      MemoryHigh = "850M";
      MemoryMax = "1G";
    };
    environment.JAVA_TOOL_OPTIONS =
      "-XX:MaxRAMPercentage=60 -XX:+ExitOnOutOfMemoryError";
  };
}
