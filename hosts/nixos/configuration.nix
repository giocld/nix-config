{ username, terminal, assets, inputs, serenity-emoji, openmono, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./tuning.nix
  ];

  boot.loader = {
    efi.canTouchEfiVariables = true;
    systemd-boot = {
      enable = true;
      # 256M ESP, ~27M per generation: keep few.
      configurationLimit = 5;
      # Max firmware resolution; only visible while holding Space.
      consoleMode = "max";
    };
    timeout = 0;
  };

  boot.kernelParams = [
    # Disable PSR: breaks s2idle resume on AMD APUs.
    "amdgpu.dcdebugmask=0x10"
    # Scatter-gather display path can wedge the whole resume on Krackan Point
    # (Ryzen AI 3xx) s2idle; a contiguous framebuffer avoids it.
    "amdgpu.sg_display=0"
    # Drop the firmware BGRT logo from the framebuffer.
    "bgrt_disable"
    # Suppress boot text flashes between firmware, kernel and Plymouth.
    "vt.global_cursor_default=0"
    "udev.log_level=3"
    "systemd.show_status=0"
    # Use the firmware framebuffer for the splash so it shows before amdgpu
    # appears from udev coldplug, ~6s in.
    "plymouth.use-simpledrm=1"
  ];

  # Errors only on the console (default is 4); Plymouth covers the rest.
  boot.consoleLogLevel = 3;

  # No disk swap; zram with zstd gives ~3:1 on 14GiB of RAM before OOM.
  zramSwap = {
    enable = true;
    memoryPercent = 50;
    algorithm = "zstd";
    priority = 100;
  };

  boot.plymouth.enable = true;
  stylix.targets.plymouth = {
    logo = assets.boot;
    logoAnimated = true;
  };

  console.keyMap = lib.mkForce "us";

  networking.hostName = "nixos";
  networking.firewall.checkReversePath = "loose";
  # LocalSend uses one port for transfer and multicast discovery.
  networking.firewall.allowedTCPPorts = [ 53317 ];
  networking.firewall.allowedUDPPorts = [ 53317 ];
  networking.networkmanager = {
    enable = true;
    wifi.backend = "iwd";
    # Powersave off: ~258 to 286Mbit/s and ping jitter 7.5ms to 0.5ms,
    # at some cost in idle battery.
    wifi.powersave = false;
  };
  networking.wireless.iwd = {
    enable = true;
    settings.Settings.AlwaysRandomizeAddress = true;
  };

  # GC is handled by programs.nh.clean; nix.gc would be a second timer on the
  # same job.

  time.timeZone = "Europe/Athens";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_GB.UTF-8";
    LC_IDENTIFICATION = "en_GB.UTF-8";
    LC_MEASUREMENT = "en_GB.UTF-8";
    LC_MONETARY = "en_GB.UTF-8";
    LC_NAME = "en_GB.UTF-8";
    LC_NUMERIC = "en_GB.UTF-8";
    LC_PAPER = "en_GB.UTF-8";
    LC_TELEPHONE = "en_GB.UTF-8";
    LC_TIME = "en_GB.UTF-8";
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # Steam/Wine need 32-bit Mesa+Vulkan
  };
  # ROCm OpenCL (gfx1150/1151 supported).
  hardware.amdgpu.opencl.enable = true;
  hardware.uinput.enable = true;

  # iio-sensor-proxy: accelerometer on the system bus for iio-hyprland
  # auto-rotate.
  hardware.sensor.iio.enable = true;

  hardware.bluetooth.enable = true;

  security.rtkit.enable = true;
  security.sudo.wheelNeedsPassword = false;

  # Hyprlock needs its own PAM service or it locks but never accepts the password.
  security.pam.services.hyprlock = { };

  # Real login keyring for Secret Service apps (Crypt, browsers): greetd's PAM
  # creates it at first login and unlocks it at every login.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.speechd.enable = false;

  services.journald.settings.Journal.SystemMaxUse = "500M";

  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
    # Lid switch ignored: s2idle freezes this machine, so closing the lid means
    # a power cycle. Revert to "suspend" once the resume hang is fixed.
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
  };

  services.greetd = {
    enable = true;

    settings = let
      # Launch via start-hyprland, not the raw binary: avoids the startup
      # warning and sets up the environment.
      command = "${pkgs.hyprland}/bin/start-hyprland > /dev/null";
    in {
      # No initial_session: greetd would auto-login at boot and skip tuigreet.
      # No `user` override: the greeter owns the socket permissions.
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --cmd '${command}'";
      };
    };
  };

  programs = {
    hyprland.enable = true;

    fish.enable = true;

    # Provide /lib64/ld-linux-x86-64.so.2 for unpatched prebuilt binaries
    # (e.g. magnitude-cli).
    nix-ld = {
      enable = true;

      # Runtime libraries for unpatched prebuilt games, notably SDL2-based
      # Ren'Py titles: SDL dlopens X11/Wayland/GL/audio backends from here.
      libraries = with pkgs; [
        alsa-lib
        dbus
        flac
        libGL
        libdecor
        libogg
        libpulseaudio
        libvorbis
        libx11
        libxcb
        libxcursor
        libxext
        libxfixes
        libxi
        libxkbcommon
        libxrandr
        opusfile
        pipewire
        systemd
        wayland
      ];
    };

    fuse.userAllowOther = true;

    nh = {
      enable = true;

      clean = {
        enable = true;
        extraArgs = "--keep-since 4d --keep 3";
      };

      flake = lib.mkForce "/home/gio/Projects/nix-config";
    };

    thunar = {
      enable = true;

      plugins = [
        pkgs.thunar-archive-plugin
        pkgs.thunar-volman
      ];
    };

    xfconf.enable = true;
  };

  # Watt implements net.hadess.PowerProfiles for waybar. The nixpkgs module writes
  # /etc/watt.toml without pointing the daemon at it, so WATT_CONFIG is set below.
  services.watt = {
    enable = true;

    settings.rule = [
      # watt's DSL has no string equality, so plans are gated on what their name
      # resolves to: "performance" is a governor and profile, "power-saver" neither.
      {
        name = "manual-performance";
        priority = 102;
        "if" = {
          all = [
            { is-governor-available = "$power-profile-preference"; }
            { is-platform-profile-available = "$power-profile-preference"; }
          ];
        };
        # Not governor/platform-profile=performance: on amd-pstate-epp that pins
        # max frequency and raises the TDP cap, giving 90-100C under load.
        cpu = {
          governor = { "if" = { is-governor-available = "powersave"; }; "then" = "powersave"; };
          energy-performance-preference = { "if" = { is-energy-performance-preference-available = "performance"; }; "then" = "performance"; };
          turbo = { "if" = "?turbo-available"; "then" = true; };
        };
        power.platform-profile = { "if" = { is-platform-profile-available = "balanced"; }; "then" = "balanced"; };
      }
      {
        name = "manual-balanced";
        priority = 101;
        "if" = {
          all = [
            { not = { is-governor-available = "$power-profile-preference"; }; }
            { is-platform-profile-available = "$power-profile-preference"; }
          ];
        };
        cpu = {
          governor = { "if" = { is-governor-available = "powersave"; }; "then" = "powersave"; };
          energy-performance-preference = { "if" = { is-energy-performance-preference-available = "balance_performance"; }; "then" = "balance_performance"; };
          turbo = { "if" = "?turbo-available"; "then" = true; };
        };
        power.platform-profile = "$power-profile-preference";
      }
      {
        name = "manual-power-saver";
        priority = 100;
        "if" = {
          all = [
            { not = { is-governor-available = "$power-profile-preference"; }; }
            { not = { is-platform-profile-available = "$power-profile-preference"; }; }
          ];
        };
        cpu = {
          governor = { "if" = { is-governor-available = "powersave"; }; "then" = "powersave"; };
          energy-performance-preference = { "if" = { is-energy-performance-preference-available = "power"; }; "then" = "power"; };
          turbo = { "if" = "?turbo-available"; "then" = false; };
        };
        power.platform-profile = { first-available-platform-profile = [ "low-power" "quiet" ]; };
      }
    ];
  };

  systemd.services.watt.environment.WATT_CONFIG = "/etc/watt.toml";

  # HM activation runs before the session bus, and the gvfsd-fuse fallback to
  # $HOME/.gvfs leaves a dead mount that breaks listing $HOME in Nautilus.
  systemd.services."home-manager-gio".environment.GVFS_DISABLE_FUSE = "1";

  services = {
    blueman.enable = true;
    gvfs.enable = true;
    tumbler.enable = true;
  };

  # Suwayomi manga server, bundled WebUI at http://localhost:4567.
  services.suwayomi-server.enable = true;

  xdg.portal = {
    enable = true;
    config.common.default = "hyprland";
  };

  # blueman picks its tray backend once at startup and without waybar falls back
  # to an invisible X11 tray; pin the display env, a stale socket crashes GTK init.
  systemd.user.services.blueman-applet = {
    after = [ "waybar.service" ];
    serviceConfig.Environment = "DISPLAY=:0 WAYLAND_DISPLAY=wayland-1";
  };

  services.udev.packages = [
    pkgs.swayosd
  ];

  systemd.services.swayosd-libinput-backend = {
    description = "swayosd libinput backend";

    documentation = [
      "https://github.com/erikreider/swayosd"
    ];

    wantedBy = [ "graphical.target" ];
    partOf = [ "graphical.target" ];
    after = [ "graphical.target" ];

    serviceConfig = {
      Type = "dbus";
      BusName = "org.erikreider.swayosd";
      ExecStart = "${pkgs.swayosd}/bin/swayosd-libinput-backend";
      Restart = "on-failure";
    };
  };

  virtualisation = {
    containers.enable = true;

    podman = {
      enable = true;
      dockerCompat = true;

      defaultNetwork.settings.dns_enabled = true;
    };
  };

  users.users.${username} = {
    isNormalUser = true;
    shell = pkgs.fish;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    initialPassword = "changeme";
  };

  users.groups = {
    input.members = [ username ];
    uinput.members = [ username ];
  };

  nix.settings = {
    auto-optimise-store = true;

    # 16 threads / 14 GiB: unlimited parallel builds ran out of memory on a big
    # Rust build. 2 builds at a time, 8 threads each.
    cores = 8;
    max-jobs = 2;

    experimental-features = [
      "flakes"
      "nix-command"
    ];

    substituters = [
      "https://cache.nixos.org"
      "https://anyrun.cachix.org"
      "https://devenv.cachix.org"
      "https://nix-community.cachix.org"
    ];

    trusted-public-keys = [
      "anyrun.cachix.org-1:pqBobmOjI7nKlsUMV25u9QHa9btJK65/C8vnO3p346s="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "hydra.nixos.org-1:CNHJZBh9K4tP3EKF6FkkgeVYsS3ohTl+oS0Qa8bezVs="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];

    trusted-users = [
      "@wheel"
      "root"
    ];
  };

  nixpkgs.config.allowUnfree = true;

  stylix = {
    enable = true;

    # Stylix's release metadata lags nixpkgs; with follows the check is noise.
    enableReleaseChecks = false;

    # Stylix has no KDE Qt backend; Plasma's look comes from plasma-manager and
    # the panel colorizer in home/kde.nix.
    targets.qt.enable = false;

    # Solitude palette plus its starry mountaineer wallpaper.
    image = assets.solitude;

    polarity = "dark";

    # Same palette, scaled ~14% darker across every base16 slot.
    base16Scheme = assets.solitude-dark;

    cursor = {
      size = 22;
      name = "macOS";
      package = pkgs.apple-cursor;
    };

    fonts = {
      emoji = {
        name = "SerenityOS Emoji";
        package = serenity-emoji;
      };

      serif = {
        name = "OpenMono Nerd";
        package = openmono;
      };

      sansSerif = {
        name = "OpenMono Nerd";
        package = openmono;
      };

      monospace = {
        name = "OpenMono Nerd";
        package = openmono;
      };
    };
  };
  stylix.targets.gnome-text-editor.enable = false;

  # Chromium policies make Chromium-based browsers (Helium, Chrome) report
  # "managed by your organisation" and lock their theme.
  stylix.targets.chromium.enable = false;

  home-manager.users.${username} = {
    home.persistence = lib.mkForce {};

    stylix.targets.gnome-text-editor.enable = false;

    stylix.icons = {
      enable = true;

      dark = "Colloid-Gruvbox-Dark";

      package = (pkgs.colloid-icon-theme.overrideAttrs (old: {
        preInstall = old.preInstall or "" + ''
          echo "[categories@2x/22]" >> ./src/index.theme
          echo "Size=22" >> ./src/index.theme
          echo "Scale=2" >> ./src/index.theme
          echo "Context=Categories" >> ./src/index.theme
          echo "Type=Fixed" >> ./src/index.theme
        '';
      })).override {
        schemeVariants = [ "gruvbox" ];
      };
    };

    wayland.windowManager.hyprland.settings = {
      monitor = lib.mkForce [
        {
          output = "eDP-1";
          mode = "preferred";
          position = "auto";
          scale = 1;

          # EDID advertises 10 bpc; Hyprland defaults to 8-bit and then warns
          # about wide color gamut while the display is not in 10-bit mode.
          bitdepth = 10;
        }
      ];

      workspace_rule = [
        { workspace = "1";  monitor = "eDP-1"; }
        { workspace = "2";  monitor = "eDP-1"; }
        { workspace = "3";  monitor = "eDP-1"; }
        { workspace = "4";  monitor = "eDP-1"; }
        { workspace = "5";  monitor = "eDP-1"; }
        { workspace = "6";  monitor = "eDP-1"; }
        { workspace = "7";  monitor = "eDP-1"; }
        { workspace = "8";  monitor = "eDP-1"; }
        { workspace = "9";  monitor = "eDP-1"; }
        { workspace = "10"; monitor = "eDP-1"; }
      ];

      # Window decoration lives in home/wm.nix; an override here would shadow it.
    };
  };

  environment.sessionVariables.GDK_SCALE = lib.mkForce "1";

  environment.persistence = lib.mkForce {};

  environment.pathsToLink = [
    "/share/soundfonts"
  ];

  boot.tmp.useTmpfs = true;

  services.fwupd.enable = true;

  environment.systemPackages = with pkgs; [
    networkmanager
    iw
    blueman
    docker-compose
    podman-compose
    podman-tui
    dive
    devenv
    android-tools

    soundfont-fluid

    swayosd
    obs-studio

    # Observability: thermals / freq / SSD / GPU / USB / video accel
    lm_sensors
    linuxPackages.cpupower
    smartmontools
    nvme-cli
    vulkan-tools
    mesa-demos
    usbutils
    libva-utils

    # GPU compute verify
    clinfo
    rocmPackages.rocminfo
    rocmPackages.rocm-smi
  ];

  system.stateVersion = "24.11";
}
