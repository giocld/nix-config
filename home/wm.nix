{
  config,
  lib,
  terminal,
  pkgs,
  inputs,
  ...
}:

let
  colors = config.lib.stylix.colors.withHashtag;

  lua = lib.generators.mkLuaInline;
  bind = key: action: { _args = [ key (lua action) ]; };
  exec = key: cmd: bind key ''hl.dsp.exec_cmd("${cmd}")'';
  mouseBind = key: action: { _args = [ key (lua action) { mouse = true; } ]; };
  script = name: {
    source = ./files/.local/bin/${name};
    executable = true;
  };

  # SUPER + ALT + T: toggle the IdeaPad touchscreen; the pen is unaffected.
  # Hyprland 0.56 with Lua config rejects `hyprctl keyword`, so use `hl.device`.
  touch-toggle = pkgs.writeShellScriptBin "touch-toggle" ''
    dev="wacom-hid-53ec-finger"
    state="''${XDG_STATE_HOME:-$HOME/.local/state}/touchscreen-disabled"
    if [[ -f "$state" ]]; then
      rm -f "$state"
      hyprctl eval "hl.device({ name = '$dev', enabled = true })" >/dev/null
      msg="touch ON"
    else
      mkdir -p "$(dirname "$state")"
      : > "$state"
      hyprctl eval "hl.device({ name = '$dev', enabled = false })" >/dev/null
      msg="touch OFF (pen mode)"
    fi
    notify-send -t 1500 "Touchscreen" "$msg"
  '';

  # SUPER + ALT + L: keep running with the lid closed (no suspend, so no lock).
  # Must start from inside the session: polkit denies lid inhibitors to user
  # services (allow_any = no), so no systemd-run.
  lid-awake = pkgs.writeShellScriptBin "lid-awake" ''
    tag="lid-awake-inhibitor"
    # Killing the sleep child lets systemd-inhibit exit and release the lock.
    if pid="$(${pkgs.procps}/bin/pgrep -d, -f -- "--who=$tag")"; then
      ${pkgs.procps}/bin/pkill -P "$pid"
      notify-send -t 2000 "Lid" "closing the lid suspends again"
    else
      ${pkgs.util-linux}/bin/setsid -f systemd-inhibit --what=handle-lid-switch \
        --who="$tag" --why="Keep agents running with the lid closed" \
        --mode=block sleep infinity >/dev/null 2>&1
      notify-send -t 2000 "Lid" "stays awake with the lid closed"
    fi
  '';

  # hyprlock errors out when a lock is already held, and the keybind and
  # swayidle can race, so guard with pidof.
  lock = pkgs.writeShellScriptBin "lock" ''
    pidof hyprlock >/dev/null 2>&1 || exec ${pkgs.hyprlock}/bin/hyprlock "$@"
  '';

  # The Lua config rejects plain `hyprctl dispatch dpms off`.
  dpms = state: "${pkgs.hyprland}/bin/hyprctl dispatch 'hl.dsp.dpms({action = \"${state}\"})'";

  # swayidle -w holds sleep until before-sleep exits, but hyprlock only exits
  # on unlock; so start it detached and hold sleep just until it is up.
  lock-for-sleep = pkgs.writeShellScript "lock-for-sleep" ''
    ${pkgs.util-linux}/bin/setsid -f ${lock}/bin/lock
    for _ in $(seq 1 20); do
      ${pkgs.procps}/bin/pidof hyprlock >/dev/null && break
      sleep 0.1
    done
    sleep 0.5
  '';

  idle = pkgs.writeShellScript "idle" ''
    exec ${pkgs.swayidle}/bin/swayidle -w \
      before-sleep ${lock-for-sleep} \
      lock ${lock}/bin/lock \
      after-resume ${lib.escapeShellArg "${dpms "off"}; sleep 1; ${dpms "on"}"}
  '';

  # SUPER + C: pick a clipboard-history entry in anyrun (stdin plugin).
  clip-picker = pkgs.writeShellScriptBin "clip-picker" ''
    selection="$(cliphist list | anyrun --plugins libstdin.so)"
    [[ -n "$selection" ]] && cliphist decode <<<"$selection" | wl-copy
  '';

  # GTK4 panel for the AI usage waybar module (Claude, OpenCode Go, Mistral, Antigravity).
  pythonWithGtk = pkgs.python3.withPackages (ps: [ ps.pygobject3 ]);
  giTypelibPath = lib.makeSearchPath "lib/girepository-1.0" [
    pkgs.gtk4
    pkgs.graphene
    pkgs.glib.out
    pkgs.pango.out
    pkgs.gdk-pixbuf
    pkgs.gobject-introspection
    pkgs.harfbuzz
    pkgs.cairo
    pkgs.at-spi2-core
  ];
  ai-usage-panel = pkgs.writeShellScriptBin "ai-usage-panel" ''
    export GI_TYPELIB_PATH="${giTypelibPath}''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
    export XDG_DATA_DIRS="${pkgs.gtk4}/share:${pkgs.adwaita-icon-theme}/share:${pkgs.gsettings-desktop-schemas}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
    export GDK_BACKEND="''${GDK_BACKEND:-wayland}"
    exec ${pythonWithGtk}/bin/python3 ${config.home.homeDirectory}/.local/share/ai-usage/panel.py "$@"
  '';

in
{
  home.packages = with pkgs; [
    hyprpaper
    hyprpicker
    swayidle
    grimblast
    slurp
    wl-clipboard
    bluetui
    impala
    proton-vpn
    libnotify
    zenity
    playerctl
    curl
    wireguard-tools
    procps
    iio-hyprland
    touch-toggle
    lid-awake
    lock
    clip-picker
  ];

  # Cat animation for waybar (sits next to the clock); colored base06 via CSS.
  home.file.".local/bin/catloop.sh" = script "catloop.sh";

  # Power plan picker (fuzzel dmenu, watt's net.hadess.PowerProfiles on D-Bus);
  # opened by clicking the waybar battery module.
  home.file.".local/bin/power-menu" = script "power-menu";

  # Keyboard layout picker (anyrun stdin plugin); clicked from the waybar language module.
  home.file.".local/bin/layout-menu" = script "layout-menu";

  # Wi-Fi picker (anyrun stdin plugin); clicked from the waybar wifi module.
  home.file.".local/bin/wifi-menu" = script "wifi-menu";

  # Waycat font: maps catloop.sh letters to cat frames; the cat renders nothing without it.
  home.file.".local/share/fonts/Waycat.ttf" = {
    source = ./files/.local/share/fonts/Waycat.ttf;
  };

  # AI provider usage: waybar module fetcher + GTK popup panel.
  home.file.".local/bin/ai-usage" = script "ai-usage";
  home.file.".local/bin/ai-usage-panel" = {
    source = "${ai-usage-panel}/bin/ai-usage-panel";
    executable = true;
  };
  home.file.".local/share/ai-usage/panel.py" = {
    source = ./files/.local/share/ai-usage/panel.py;
  };

  home.file.".config/hypr/hyprlock/battery.sh" = {
    source = ./files/.config/hypr/hyprlock/battery.sh;
    executable = true;
  };

  # Lock-screen dashboard scripts (CPU/RAM, VPN, now playing, weather).
  home.file.".config/hypr/hyprlock/widgets".source = ./files/.config/hypr/hyprlock/widgets;

  services = {
    swayosd = {
      enable = true;
      stylePath = ./files/.config/swayosd/style.css;
    };

    # Hyprstellar's notification setup (control center + popups). SwayNC owns
    # org.freedesktop.Notifications, so dunst must stay disabled.
    swaync = {
      enable = true;

      settings = builtins.fromJSON (builtins.readFile ./files/.config/swaync/config.json);

      # The Hyprstellar CSS expects pywal's @foreground/@colorN names; feed it
      # the Stylix (Solitude) palette instead.
      style =
        ''
          @define-color foreground ${colors.base05};
          @define-color background ${colors.base00};
          @define-color cursor ${colors.base05};
          @define-color color0 ${colors.base00};
          @define-color color1 ${colors.base01};
          @define-color color2 ${colors.base09};
          @define-color color3 ${colors.base0A};
          @define-color color4 ${colors.base0D};
          @define-color color5 ${colors.base04};
          @define-color color6 ${colors.base0C};
          @define-color color7 ${colors.base05};
          @define-color color8 ${colors.base03};
          @define-color color9 ${colors.base08};
          @define-color color10 ${colors.base0B};
          @define-color color11 ${colors.base0A};
          @define-color color12 ${colors.base0D};
          @define-color color13 ${colors.base0D};
          @define-color color14 ${colors.base0C};
          @define-color color15 ${colors.base07};
        ''
        # The raw Stylix palette by name, for the restyled panel and popups.
        + lib.concatMapStrings (n: "@define-color ${n} ${colors.${n}};\n") [
          "base00" "base01" "base02" "base03" "base04" "base05" "base06" "base07"
          "base08" "base09" "base0A" "base0B" "base0C" "base0D" "base0E" "base0F"
        ]
        + builtins.readFile ./files/.config/swaync/style/notifications.css
        + builtins.readFile ./files/.config/swaync/style/control-center.css;
    };

    cliphist.enable = true;
  };

  # Touchscreen extras: auto-rotation from the IIO accelerometer, on
  # graphical-session.target like the other session services.
  systemd.user.services = {
    # Gated on %t/hypr, which only exists while Hyprland runs, so Plasma skips
    # them (swaync would otherwise take over org.freedesktop.Notifications).
    swaync.Unit.ConditionPathIsDirectory = [ "%t/hypr" ];
    hyprpaper.Unit.ConditionPathIsDirectory = [ "%t/hypr" ];

    iio-hyprland = {
      Unit = {
        Description = "Auto-rotate the internal display (IIO accelerometer)";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        # Under Plasma there is no Hyprland socket, so wait briefly and exit
        # cleanly instead of crash-looping.
        ExecStart = "${pkgs.writeShellScript "iio-hyprland-guard" ''
          for _ in $(seq 1 20); do
            if "${pkgs.hyprland}/bin/hyprctl" monitors >/dev/null 2>&1; then
              exec "${pkgs.iio-hyprland}/bin/iio-hyprland"
            fi
            sleep 0.5
          done

          echo "iio-hyprland: no Hyprland session found, not starting" >&2
          exit 0
        ''}";
        Restart = "on-failure";
        RestartSec = 2;
        # It shells out to hyprctl and jq, so both must be on PATH.
        Environment = "PATH=${pkgs.jq}/bin:${pkgs.hyprland}/bin:/run/current-system/sw/bin";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    # Started at login with its window closed right away (closing only hides
    # it, so mail keeps syncing); opening Crypt from anyrun reuses this instance.
    crypt = {
      Unit = {
        Description = "Crypt mail (background)";
        After = [ "graphical-session.target" "swaync.service" ];
        PartOf = [ "graphical-session.target" ];
        ConditionPathIsDirectory = [ "%t/hypr" ];
      };
      Service = {
        ExecStart = "${pkgs.crypt}/bin/inbox";
        # Wait for the window to map, then close it by class.
        ExecStartPost = "${pkgs.writeShellScript "crypt-hide" ''
          for _ in $(seq 1 60); do
            if ${pkgs.hyprland}/bin/hyprctl clients -j | ${pkgs.jq}/bin/jq -e 'any(.class == "ly.anoma.inbox")' >/dev/null; then
              exec ${pkgs.hyprland}/bin/hyprctl dispatch 'hl.dsp.window.close({window = "class:^(ly\\.anoma\\.inbox)$"})'
            fi
            sleep 0.5
          done
        ''}";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };

  # Crypt's icon: the app asks for "ly.anoma.inbox" by name, so this
  # user-level scalable icon wins over the packaged PNGs.
  home.file.".local/share/icons/hicolor/scalable/apps/ly.anoma.inbox.svg".text = ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" shape-rendering="crispEdges">
      <rect x="2" y="2" width="60" height="60" fill="${colors.base01}" stroke="${colors.base03}" stroke-width="4"/>
      <rect x="12" y="18" width="40" height="28" fill="none" stroke="${colors.base05}" stroke-width="3"/>
      <polyline points="13.5,19.5 32,34 50.5,19.5" fill="none" stroke="${colors.base05}" stroke-width="3" shape-rendering="geometricPrecision"/>
      <rect x="44" y="10" width="12" height="12" fill="${colors.base09}" stroke="${colors.base01}" stroke-width="2"/>
    </svg>
  '';

  programs = {
    anyrun = {
      enable = true;

      config = {
        plugins = with inputs.anyrun.packages.${pkgs.stdenv.hostPlatform.system}; [
          applications
          translate
          rink
        ];

        hideIcons = true;
      };

      extraCss = ''
        * {
          border-radius: 0px;
          border-width: 4px;
        }
      '';
    };

    waybar = {
      enable = true;

      settings.main = {
        height = 1;

        layer = "top";
        position = "bottom";

        modules-left = [
          "hyprland/workspaces"
          "hyprland/language"
        ];

        modules-center = [
          "clock"
          "custom/cpucat"
        ];

        modules-right = [
          "custom/ai-usage"
          "network#wifi"
          "pulseaudio"
          "battery"
          "tray"
        ];

        "hyprland/workspaces" = {
          # Pin 5 tiles on every monitor; the key is a monitor name ("*"), not a workspace id.
          persistent-workspaces = {
            "*" = 5;
          };
        };

        # Internal keyboard only: other devices (e.g. the Bluetooth keyboard)
        # break waybar's layout-event parsing.
        "hyprland/language" = {
          keyboard-name = "at-translated-set-2-keyboard";
          on-click = "${config.home.homeDirectory}/.local/bin/layout-menu";
        };

        clock = {
          tooltip = true;
          tooltip-format = "{:%d/%m/%y}";
        };

        # No interval: catloop.sh runs forever and waybar keeps reading its output.
        "custom/cpucat" = {
          exec = "~/.local/bin/catloop.sh";
          spacing = 1;
          format = "{}";
          tooltip = true;
        };

        # Claude / OpenCode Go / Mistral / Antigravity usage; click opens the panel.
        "custom/ai-usage" = {
          exec = "${config.home.homeDirectory}/.local/bin/ai-usage bar";
          return-type = "json";
          interval = 60;
          format = "{}";
          tooltip = true;
          on-click = "${config.home.homeDirectory}/.local/bin/ai-usage-panel --toggle";
        };

        # Nerd Font glyphs, from the same family as the bar text.
        "network#wifi" = {
          interface = "wlan0";
          format-linked = "eth";
          format-ethernet = "eth";
          format-disconnected = "wifi off";
          format-wifi = " {signalStrength}%";
          tooltip-format = "{essid}";
          on-click = "${config.home.homeDirectory}/.local/bin/wifi-menu";
        };

        pulseaudio = {
          format = "{icon} {volume}%";
          format-icons = [ "" "" "" ];
          format-muted = " muted";
          on-click = "${config.home.homeDirectory}/.local/bin/audio-menu input";
          on-click-right = "${config.home.homeDirectory}/.local/bin/audio-menu output";
          on-click-middle = "exec swayosd-client --output-volume=mute-toggle";
        };

        # Clicking the battery % opens the fuzzel power-menu.
        battery = {
          format = "{icon} {capacity}%";
          format-icons = [ "" "" "" "" "" ];
          format-time = "{H}h{M}m";
          tooltip-format = "{time}\nClick to pick power plan";
          on-click = "${config.home.homeDirectory}/.local/bin/power-menu";
        };
      };

      style = ''
        * {
          border-radius: 0px;
          border-width: 0px;
          font-weight: normal;
        }

        window#waybar {
          /* base00 at 55%: translucent so the waybar layer rule's blur shows through */
          background-color: rgba(14, 16, 18, 0.55);
          color: ${colors.base05};
          border-top: 1px solid ${colors.base01};
        }

        tooltip {
          background: ${colors.base00};
          border-color: ${colors.base0E};
        }

        #workspaces button {
          color: ${colors.base0E};
          padding-left: 9px;
          padding-right: 8px;
        }
        #workspaces button.active,
        #workspaces button.focused {
          background: ${colors.base0D};
          color: ${colors.base00};
        }

        /* Pull the layout label clear of the five workspace tiles.
           base.css sets padding: 0 5px, so this needs more specificity. */
        window#waybar #language {
          padding-left: 26px;
        }

        #custom-cpucat {
          font-family: "Waycat", monospace;
          font-size: 32px;
          font-weight: bold;
          color: ${colors.base06};
          padding-left: 8px;
          padding-right: 8px;
        }

        #custom-ai-usage {
          padding: 0 5px;
        }
        #custom-ai-usage.warning,
        #custom-ai-usage.critical {
          color: ${colors.base09};
        }
      ''
      + (builtins.readFile ./files/.config/waybar/base.css);
    };

    hyprlock = {
      enable = true;

      # From xeji01/hyprstellar/hyprlock.conf; the @...@ tokens are filled with
      # the Stylix palette and wallpaper.
      extraConfig =
        let
          c = config.lib.stylix.colors;
        in
        builtins.replaceStrings
          [
            "@wallpaper@"
            "@foreground@"
            "@foreground-alt@"
            "@accent@"
            "@fail@"
            "@placeholder@"
            "@input-bg@"
            "@panel-bg@"
            "@panel-border@"
          ]
          [
            (toString config.stylix.image)
            "rgba(${c.base05}ff)"
            "rgba(${c.base05}4d)"
            "rgba(${c.base0D}ff)"
            "rgba(${c.base09}cc)"
            "##${c.base03}"
            "rgba(${c.base00}cc)"
            "rgba(${c.base00}eb)"
            "rgba(${c.base05}40)"
          ]
          (builtins.readFile ./files/.config/hypr/hyprlock.conf);
    };

    # Fallback only; the keybind and swayidle use hyprlock.
    swaylock.enable = true;

    kitty = {
      enable = true;

      settings = {
        confirm_os_window_close = 0;
      };
    };
  };

  wayland.windowManager.hyprland = {
    enable = true;

    configType = "lua";

    package = null;
    portalPackage = null;

    systemd = {
      enable = false;
      variables = [ ];
    };

    # Hyprspace must load at config parse so its Lua API (hl.plugin.overview.*)
    # reaches the binds; hyprgrass is pinned to this Hyprland (pkgs/hyprgrass.nix).
    plugins = [
      pkgs.Hyprspace
      pkgs.hyprgrass
    ];

    # hl.plugin.load only runs after the first config pass, so anything that
    # touches hl.plugin.hyprgrass errors on startup unless guarded.
    extraLuaFiles.hyprgrass = ''
      if not hl.plugin.hyprgrass then
        return
      end

      hl.config({
        plugin = {
          hyprgrass = {
            -- Docs recommend well above 1.0 on direct-touch screens.
            sensitivity = 4.0,
          },
        },
      })

      -- Hold, then drag: move the window (SUPER + left-drag equivalent).
      hl.plugin.hyprgrass.bind({
        pattern = { kind = "longpress", fingers = 1 },
        action = hl.dsp.window.drag(),
        mouse = true,
      })

      -- Two-finger hold, then drag: resize (SUPER + right-drag equivalent).
      hl.plugin.hyprgrass.bind({
        pattern = { kind = "longpress", fingers = 2 },
        action = hl.dsp.window.resize(),
        mouse = true,
      })

      -- Swipe up from the bottom edge: Hyprspace overview.
      hl.plugin.hyprgrass.bind({
        pattern = { kind = "edge", origin = "down", direction = "up" },
        action = function() hl.plugin.overview.toggle() end,
      })

      -- Three-finger tap: toggle fullscreen (video on a convertible).
      hl.plugin.hyprgrass.bind({
        pattern = { kind = "tap", fingers = 3 },
        action = hl.dsp.window.fullscreen_state({ internal = 1, client = 1, action = "toggle" }),
      })

      -- Four-finger tap: close the focused window.
      hl.plugin.hyprgrass.bind({
        pattern = { kind = "tap", fingers = 4 },
        action = hl.dsp.window.close(),
      })

      -- Two-finger pinch out: toggle fullscreen.
      hl.plugin.hyprgrass.bind({
        pattern = { kind = "pinch", fingers = 2, direction = "pinchout" },
        action = hl.dsp.window.fullscreen_state({ internal = 1, client = 1, action = "toggle" }),
      })
    '';

    settings = {
      monitor = [
        {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1.0;
        }
      ];

      config = {
        # Must live under `config`: a top-level `gestures` key render-prefix-matches
        # hl.gestures(), which does not exist in 0.56. Also an int, not a bool.
        gestures = {
          workspace_swipe_touch = 1;
        };

        decoration = {
          blur = {
            enabled = true;
            passes = 2;
            size = 6;
            vibrancy = 0.2;
          };

          shadow = {
            enabled = false;
          };

          active_opacity = 0.99;
          inactive_opacity = 0.95;
          rounding = 1;
        };

        dwindle = {
          smart_split = false;
          smart_resizing = true;
        };

        misc = {
          disable_hyprland_logo = true;
          disable_splash_rendering = true;

          # Home Manager swaps hyprland.lua and plugin store paths on switch.
          # Letting a running Hyprland hot-reload those can load plugins built
          # against newer hyprutils/hyprgraphics into the old process and crash;
          # restart the session instead (manual `hyprctl reload` still works).
          disable_autoreload = true;
        };

        xwayland = {
          force_zero_scaling = true;
        };

        general = {
          border_size = 4;
          gaps_in = 1;
          gaps_out = 1;
          layout = "dwindle";
        };

        group = {
          groupbar = {
            # Use the rice font; the default tab font was too small to read.
            font_family = "OpenMono Nerd";
            font_size = 12;
            height = 18;
          };
        };

        animations = {
          enabled = false;
        };

        input = {
          kb_layout = "us, gr";
          repeat_rate = 40;
          repeat_delay = 200;

          touchpad = {
            # false = software button areas, so a bottom-right press is a right
            # click; clickfinger reads finger count and drops the corner zones.
            clickfinger_behavior = false;
            disable_while_typing = false;
            natural_scroll = true;
            tap_to_click = true;
          };
        };
      };

      # kitty restores the last window's maximized state, which Hyprland 0.56
      # turns into a move to the other monitor plus fullscreen; suppress that.
      window_rule = [
        {
          name = "suppress-kitty-maximize";
          match = {
            class = "^kitty$";
          };
          suppress_event = "maximize";
        }
        {
          name = "suppress-kitty-fullscreen";
          match = {
            class = "^kitty$";
          };
          suppress_event = "fullscreen";
        }

        # The wifi password prompt is a dialog, not a tiled window.
        {
          name = "float-zenity";
          match = {
            class = "^(zenity)$";
          };
          float = true;
        }

        # AI usage popup from the waybar module.
        {
          name = "ai-usage-popup";
          match = {
            class = "^(org\\.gio\\.aiusage)$";
          };
          float = true;
          # border_size, not decorate = false: decorate = false also drops the blur.
          border_size = 0;
          no_shadow = true;
          opacity = "1.0 1.0";
          # Dropdown-style: centred on the click, flush on top of the 32px bottom bar.
          move = "cursor_x-(window_w*0.5) monitor_h-window_h-33";
        }

      ];

      # Blur behind swaync and waybar; the CSS supplies the translucent tint.
      layer_rule = [
        {
          name = "swaync-control-center";
          match = {
            namespace = "swaync-control-center";
          };
          blur = true;
          ignore_alpha = 0.0;
        }
        {
          name = "swaync-notification-window";
          match = {
            namespace = "swaync-notification-window";
          };
          blur = true;
          ignore_alpha = 0.0;
        }
        {
          name = "waybar-blur";
          match = {
            namespace = "waybar";
          };
          blur = true;
          ignore_alpha = 0.0;
        }
      ];

      # 3-finger horizontal swipe switches workspaces.
      gesture = [
        {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        }
      ];

      on = [
        {
          _args = [
            "hyprland.start"
            (lua ''
              function()
                -- Start the fake graphical-session target; without it the real target never comes up.
                hl.exec_cmd("systemctl --user start nixos-fake-graphical-session.target")
                hl.exec_cmd("waybar")
                hl.exec_cmd("${idle}")
                hl.exec_cmd("blueman-applet")
                -- hyprpaper, swayosd and cliphist run as systemd services via graphical-session.target.
              end
            '')
          ];
        }
      ];

      bind = [
        # workspace overview (Hyprspace)
        (bind "SUPER + grave" "function() hl.plugin.overview.toggle() end")
        (exec "SUPER + RETURN" "kitty")
        (exec "SUPER + SPACE" "anyrun")

        # cycle keyboard layouts (us <-> gr, see kb_layout above)
        (exec "SUPER + SHIFT + SPACE" "hyprctl switchxkblayout all next")

        # close lets the app save or hide (Crypt); kill lost Crypt's state.
        (bind "SUPER + W" "hl.dsp.window.close()")
        (exec "SUPER + E" "thunar")

        (exec "SUPER + ALT + T" "touch-toggle")
        (exec "SUPER + ALT + L" "lid-awake")
        (exec "SUPER + B" "helium")
        (exec "SUPER + SHIFT + B" "librewolf")
        (bind "SUPER + CTRL + SHIFT + W" "hl.dsp.exit()")
        (exec "SUPER + SHIFT + V" "protonvpn-app")

        (bind "SUPER + H" ''hl.dsp.focus({ direction = "left" })'')
        (bind "SUPER + J" ''hl.dsp.focus({ direction = "down" })'')
        (bind "SUPER + K" ''hl.dsp.focus({ direction = "up" })'')
        (bind "SUPER + L" ''hl.dsp.focus({ direction = "right" })'')

        (bind "SUPER + SHIFT + H" ''hl.dsp.window.move({ direction = "left" })'')
        (bind "SUPER + SHIFT + J" ''hl.dsp.window.move({ direction = "down" })'')
        (bind "SUPER + SHIFT + K" ''hl.dsp.window.move({ direction = "up" })'')
        (bind "SUPER + SHIFT + L" ''hl.dsp.window.move({ direction = "right" })'')

        # screenshots
        (exec "SUPER + S" "grimblast copy screen")
        (exec "SUPER + CTRL + S" "grimblast save screen")
        (exec "SUPER + SHIFT + S" "grimblast copy area")
        (exec "SUPER + CTRL + SHIFT + S" "grimblast save area")

        # lock screen (hyprlock)
        (exec "SUPER + CTRL + L" "lock")

        # clipboard history: wipe (SHIFT) / pick with anyrun's stdin plugin
        (exec "SUPER + SHIFT + C" "cliphist wipe")
        (exec "SUPER + C" "clip-picker")

        # media keys
        (exec "XF86MonBrightnessDown" "swayosd-client --brightness=lower")
        (exec "XF86MonBrightnessUp" "swayosd-client --brightness=raise")
        (exec "XF86AudioLowerVolume" "swayosd-client --output-volume=lower")
        (exec "XF86AudioRaiseVolume" "swayosd-client --output-volume=raise")
        (exec "XF86AudioMute" "swayosd-client --output-volume=mute-toggle")
        (exec "SUPER + P" "hyprpicker -al")
        (bind "SUPER + F" ''hl.dsp.window.fullscreen_state({internal = 1, client = 1, action = "toggle"})'')
        (bind "SUPER + SHIFT + F" ''hl.dsp.window.fullscreen_state({internal = 2, client = 2, action = "toggle"})'')

        # groups (native hyprland, shown as tabs)
        (bind "SUPER + SHIFT + T" "hl.dsp.group.toggle()")
        (bind "SUPER + T" "hl.dsp.group.next()")
      ]
      # focus / move between nodes
      ++ map (dir: bind "SUPER + ${dir}" ''hl.dsp.focus({ direction = "${dir}" })'') [
        "left"
        "right"
        "up"
        "down"
      ]
      ++ map (
        dir: bind "SUPER + SHIFT + ${dir}" ''hl.dsp.window.move({ direction = "${dir}" })''
      ) [
        "left"
        "right"
        "up"
        "down"
      ]
      ++ [
        # TODO: same as SUPER+SHIFT+arrow; meant to move to the adjacent monitor
        (bind "SUPER + CTRL + SHIFT + left" ''hl.dsp.window.move({ direction = "left" })'')
        (bind "SUPER + CTRL + SHIFT + right" ''hl.dsp.window.move({ direction = "right" })'')

        # resize window (no mouse)
        (bind "SUPER + CTRL + left" "hl.dsp.window.resize({ x = -40, y = 0, relative = true })")
        (bind "SUPER + CTRL + right" "hl.dsp.window.resize({ x = 40, y = 0, relative = true })")
        (bind "SUPER + CTRL + up" "hl.dsp.window.resize({ x = 0, y = -40, relative = true })")
        (bind "SUPER + CTRL + down" "hl.dsp.window.resize({ x = 0, y = 40, relative = true })")

        (exec "SUPER + O" "kitty opencode")
        (exec "SUPER + D" "vesktop")
        (exec "SUPER + N" "kitty nvim")

        # notification center (swaync); SUPER+N is already nvim
        (exec "SUPER + SHIFT + N" "swaync-client -t -sw")

        (exec "SUPER + V" "codium")
        (exec "SUPER + Z" "zeditor --existing")
        (exec "ALT + S" "$HOME/.local/bin/spotify")
        (exec "SUPER + I" "idea")

        # tab navigation
        (bind "SUPER + TAB" "hl.dsp.group.prev()")
        (bind "SUPER + SHIFT + TAB" "hl.dsp.group.next()")
        (bind "SUPER + M" ''hl.dsp.window.move({ workspace = "empty" })'')
        (exec "SUPER + SHIFT + E" "kitty yazi")
      ]
      ++ builtins.concatLists (
        builtins.genList (
          i:
          let
            n = i + 1;
            key = toString (lib.mod n 10);
          in
          [
            (bind "SUPER + ${key}" "hl.dsp.focus({ workspace = ${toString n} })")
            (bind "SUPER + SHIFT + ${key}" "hl.dsp.window.move({ workspace = ${toString n}, follow = false })")
          ]
        ) 10
      )
      ++ [
        # mouse binds
        (mouseBind "SUPER + mouse:272" "hl.dsp.window.drag()")
        (mouseBind "SUPER + mouse:273" "hl.dsp.window.resize()")
      ];
    };
  };

  xdg.mimeApps = {
    enable = true;

    defaultApplications =
      let
        thunar = [
          "thunar.desktop"
        ];
      in
      {
        "inode/directory" = thunar;
        "inode/mount-point" = thunar;
      };
  };

  home.file.".config/xfce4/helpers.rc".text = ''
    TerminalEmulator=${terminal}
    TerminalEmulatorDismissed=true
  '';

  # Recolor blueman's tray icon to match the waybar text color
  home.file.".local/share/icons/Colloid-Gruvbox-Dark/status/symbolic/blueman-tray-symbolic.svg".source =
    ./files/.local/share/icons/Colloid-Gruvbox-Dark/status/symbolic/blueman-tray-symbolic.svg;

  stylix.targets.waybar.enable = false;
}
