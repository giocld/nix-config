{ config, username, assets, lib, pkgs, ... }:

let
  ifGovernor = v: { "if" = { is-governor-available = v; }; "then" = v; };
  ifEpp = v: { "if" = { is-energy-performance-preference-available = v; }; "then" = v; };
  ifPlatformProfile = v: { "if" = { is-platform-profile-available = v; }; "then" = v; };
  turbo = b: { "if" = "?turbo-available"; "then" = b; };
in
{
  imports = [
    ./hardware-configuration.nix
    ./tuning.nix
  ];

  boot = {
    # s2idle resume froze on 6.18 LTS and works on 7.x: Krackan Point (Ryzen
    # AI 300) amdgpu fixes land in mainline first. Lid suspend depends on this.
    kernelPackages = pkgs.linuxPackages_latest;

    loader = {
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

    kernelParams = [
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
    consoleLogLevel = 3;

    plymouth.enable = true;

    tmp.useTmpfs = true;
  };

  # No disk swap; zram with zstd gives ~3:1 on 14GiB of RAM before OOM.
  zramSwap = {
    enable = true;
    memoryPercent = 50;
    algorithm = "zstd";
    priority = 100;
  };

  networking = {
    hostName = "nixos";
    firewall = {
      checkReversePath = "loose";
      # LocalSend uses one port for transfer and multicast discovery.
      allowedTCPPorts = [ 53317 ];
      allowedUDPPorts = [ 53317 ];
    };
    networkmanager = {
      enable = true;
      wifi.backend = "iwd";
      # Powersave off: ~258 to 286Mbit/s and ping jitter 7.5ms to 0.5ms,
      # at some cost in idle battery.
      wifi.powersave = false;
    };
    wireless.iwd = {
      enable = true;
      settings.Settings.AlwaysRandomizeAddress = true;
    };
  };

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

  services.journald.settings.Journal.SystemMaxUse = "500M";

  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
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

    nh = {
      enable = true;

      # Replaces nix.gc; enabling both would run two timers for one job.
      clean = {
        enable = true;
        extraArgs = "--keep-since 4d --keep 3";
      };

      flake = "/home/${username}/Projects/nix-config";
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
          governor = ifGovernor "powersave";
          energy-performance-preference = ifEpp "performance";
          turbo = turbo true;
        };
        power.platform-profile = ifPlatformProfile "balanced";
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
          governor = ifGovernor "powersave";
          # Balanced leans to efficiency on battery.
          energy-performance-preference = {
            "if".all = [
              "?discharging"
              { is-energy-performance-preference-available = "balance_power"; }
            ];
            "then" = "balance_power";
            "else" = "balance_performance";
          };
          turbo = turbo true;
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
          governor = ifGovernor "powersave";
          energy-performance-preference = ifEpp "power";
          turbo = turbo false;
        };
        power.platform-profile = { first-available-platform-profile = [ "low-power" "quiet" ]; };
      }
    ];
  };

  systemd.services.watt.environment.WATT_CONFIG = "/etc/watt.toml";

  # Start Suwayomi (~600M of JVM) on the first WebUI request instead of at boot,
  # and stop it after 15 idle minutes. An open WebUI tab keeps it alive, but
  # scheduled library updates only run while it is up.
  systemd.sockets.suwayomi-proxy = {
    wantedBy = [ "sockets.target" ];
    listenStreams = [ "127.0.0.1:8080" ];
  };
  systemd.services.suwayomi-proxy = {
    requires = [ "suwayomi-server.service" ];
    after = [ "suwayomi-server.service" ];
    serviceConfig = {
      # Hold the first request until the JVM accepts connections.
      ExecStartPre = pkgs.writeShellScript "wait-for-suwayomi" ''
        for _ in $(seq 1 120); do
          (exec 3<>/dev/tcp/127.0.0.1/8081) 2>/dev/null && exit 0
          sleep 0.5
        done
        exit 1
      '';
      ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd --exit-idle-time=15min 127.0.0.1:8081";
    };
  };
  systemd.services.suwayomi-server = {
    wantedBy = lib.mkForce [ ];
    unitConfig.StopWhenUnneeded = true;
  };

  # HM activation runs before the session bus, and the gvfsd-fuse fallback to
  # $HOME/.gvfs leaves a dead mount that breaks listing $HOME in Nautilus.
  systemd.services."home-manager-${username}".environment.GVFS_DISABLE_FUSE = "1";

  services = {
    blueman.enable = true;
    fwupd.enable = true;
    gvfs.enable = true;

    # Suwayomi manga server, WebUI at http://localhost:8080 (socket-activated,
    # see below). The server itself listens on 8081.
    suwayomi-server = {
      enable = true;
      settings.server = {
        ip = "127.0.0.1";
        port = 8081;
      };
    };
    tumbler.enable = true;

    udev.packages = [
      pkgs.swayosd
    ];
  };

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
      "https://anyrun.cachix.org"
      "https://devenv.cachix.org"
      "https://nix-community.cachix.org"
    ];

    trusted-public-keys = [
      "anyrun.cachix.org-1:pqBobmOjI7nKlsUMV25u9QHa9btJK65/C8vnO3p346s="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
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

    targets = {
      # Stylix has no KDE Qt backend; Plasma is themed in home/kde.nix.
      qt.enable = false;

      plymouth = {
        logo = assets.boot;
        logoAnimated = true;
      };

      gnome-text-editor.enable = false;

      # Chromium policies make Chromium-based browsers (Helium, Chrome) report
      # "managed by your organisation" and lock their theme.
      chromium.enable = false;
    };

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
        package = pkgs.serenity-emoji;
      };

      serif = {
        name = "OpenMono Nerd";
        package = pkgs.openmono-nerd;
      };

      sansSerif = {
        name = "OpenMono Nerd";
        package = pkgs.openmono-nerd;
      };

      monospace = {
        name = "OpenMono Nerd";
        package = pkgs.openmono-nerd;
      };
    };
  };

  home-manager.users.${username} = {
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

      workspace_rule = builtins.genList (i: {
        workspace = toString (i + 1);
        monitor = "eDP-1";
      }) 10;
    };
  };

  environment.sessionVariables.GDK_SCALE = lib.mkForce "1";

  environment.pathsToLink = [
    "/share/soundfonts"
  ];

  environment.systemPackages = with pkgs; [
    iw
    docker-compose
    podman-compose
    podman-tui
    dive
    devenv
    android-tools
    soundfont-fluid

    swayosd
    obs-studio

    # Observability
    lm_sensors
    config.boot.kernelPackages.cpupower
    smartmontools
    nvme-cli
    vulkan-tools
    mesa-demos
    usbutils
    libva-utils

    # GPU compute
    clinfo
    rocmPackages.rocminfo
    rocmPackages.rocm-smi
  ];

  system.stateVersion = "24.11";
}
