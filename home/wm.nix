{
  config,
  lib,
  username,
  terminal,
  pkgs,
  crypt,
  ...
}:

let
  colors = config.lib.stylix.colors.withHashtag;

  # SUPER + ALT + T: toggle the IdeaPad touchscreen (palm rejection while
  # inking); the pen digitizer is unaffected. Hyprland 0.56 with the Lua
  # config system rejects `hyprctl keyword`, so runtime device config goes
  # through `hl.device`. A state file tracks the toggle across invocations.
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

  # Hyprlock single-instance wrapper. The keybind and swayidle may race, and
  # hyprlock exits with an error when an instance already holds the lock.
  lock = pkgs.writeShellScriptBin "lock" ''
    pidof hyprlock >/dev/null 2>&1 || exec ${pkgs.hyprlock}/bin/hyprlock "$@"
  '';

  # SUPER + C: pick a clipboard-history entry in anyrun (stdin plugin) and
  # copy it. An empty pick (Esc) leaves the clipboard untouched.
  clip-picker = pkgs.writeShellScriptBin "clip-picker" ''
    selection="$(cliphist list | anyrun --plugins libstdin.so)"
    [[ -n "$selection" ]] && cliphist decode <<<"$selection" | wl-copy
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
    lock
    clip-picker
  ];

  # Cat animation for waybar (sits next to the clock); colored base06 via CSS.
  home.file.".local/bin/catloop.sh" = {
    source = ./files/.local/bin/catloop.sh;
    executable = true;
  };

  # Power plan picker (fuzzel dmenu, same style as audio-menu); talks to
  # watt's net.hadess.PowerProfiles D-Bus interface. Bound to the waybar
  # battery module's on-click: click the battery % to pick a plan.
  home.file.".local/bin/power-menu" = {
    source = ./files/.local/bin/power-menu;
    executable = true;
  };

  # Keyboard layout picker (anyrun stdin plugin: fuzzy search, same as
  # clip-picker); opened by clicking the waybar language module.
  home.file.".local/bin/layout-menu" = {
    source = ./files/.local/bin/layout-menu;
    executable = true;
  };

  # Wi-Fi picker (anyrun stdin plugin); clicked from the waybar wifi module.
  home.file.".local/bin/wifi-menu" = {
    source = ./files/.local/bin/wifi-menu;
    executable = true;
  };

  # Waycat font: maps the catloop.sh letters (A–E running, G–N sleeping)
  # to animated cat frames. Required for the cat to render at all.
  home.file.".local/share/fonts/Waycat.ttf" = {
    source = ./files/.local/share/fonts/Waycat.ttf;
  };

  # Hyprstellar hyprlock theme: geometry as-is, but recolored to the Solitude
  # palette and Monocraft in wm.nix (see programs.hyprlock.extraConfig).
  # (Its PNG assets were unused and have been removed.)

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

      # The Hyprstellar CSS is written for pywal's @foreground/@colorN names.
      # Feed it the Stylix (Solitude) palette instead of pywal.
      style =
        let
          c = config.lib.stylix.colors.withHashtag;
        in
        ''
          @define-color foreground ${c.base05};
          @define-color background ${c.base00};
          @define-color cursor ${c.base05};
          @define-color color0 ${c.base00};
          @define-color color1 ${c.base01};
          @define-color color2 ${c.base09};
          @define-color color3 ${c.base0A};
          @define-color color4 ${c.base0D};
          @define-color color5 ${c.base04};
          @define-color color6 ${c.base0C};
          @define-color color7 ${c.base05};
          @define-color color8 ${c.base03};
          @define-color color9 ${c.base08};
          @define-color color10 ${c.base0B};
          @define-color color11 ${c.base0A};
          @define-color color12 ${c.base0D};
          @define-color color13 ${c.base0D};
          @define-color color14 ${c.base0C};
          @define-color color15 ${c.base07};
        ''
        # The raw Stylix palette by name, for the restyled panel and popups.
        + lib.concatMapStrings (n: "@define-color ${n} ${c.${n}};\n") [
          "base00" "base01" "base02" "base03" "base04" "base05" "base06" "base07"
          "base08" "base09" "base0A" "base0B" "base0C" "base0D" "base0E" "base0F"
        ]
        + builtins.readFile ./files/.config/swaync/style/notifications.css
        + builtins.readFile ./files/.config/swaync/style/control-center.css;
    };

    cliphist.enable = true;
  };

  # Touchscreen extras: auto-rotation from the IIO accelerometer, riding
  # graphical-session.target like the other session services (the
  # nixos-fake-graphical-session target brings it up).
  systemd.user.services = {
    # These belong to the Hyprland session. /run/user/<uid>/hypr only exists
    # while Hyprland is running, so Plasma skips them (swaync otherwise
    # D-Bus-activates itself on every notification and takes over
    # org.freedesktop.Notifications from plasmashell).
    swaync.Unit.ConditionPathIsDirectory = [ "%t/hypr" ];
    hyprpaper.Unit.ConditionPathIsDirectory = [ "%t/hypr" ];

    iio-hyprland = {
      Unit = {
        Description = "Auto-rotate the internal display (IIO accelerometer)";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        # iio-hyprland drives Hyprland's own display config. Under Plasma
        # there is no Hyprland socket, so wait briefly for one and then exit
        # cleanly instead of crash-looping against a missing compositor.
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
        # It shells out to `hyprctl monitors -j | jq` and rotates via
        # `hyprctl eval` (Hyprland 0.56 Lua config); both must be on PATH.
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
        ExecStart = "${crypt}/bin/inbox";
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
        plugins = with pkgs.inputs.anyrun; [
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
          "network#wifi"
          "pulseaudio"
          "battery"
          "tray"
        ];

        "hyprland/workspaces" = {
          # Pin tiles 1-5 on every monitor (keys are monitor names / "*",
          # NOT workspace ids). Clicking a tile switches to it; waybar 0.16
          # emits the Lua hl.dsp protocol itself when Hyprland is Lua-configured.
          persistent-workspaces = {
            "*" = 5;
          };
        };

        # Follow the internal keyboard only: other devices (e.g. the
        # Bluetooth "(avrcp)" keyboard) break waybar's layout-event parsing.
        "hyprland/language" = {
          keyboard-name = "at-translated-set-2-keyboard";
          on-click = "/home/${username}/.local/bin/layout-menu";
        };

        clock = {
          tooltip = true;
          tooltip-format = "{:%d/%m/%y}";
        };

        # Matches the repo's README exactly: NO interval (waybar runs the
        # endless catloop.sh once and keeps reading its output).
        "custom/cpucat" = {
          exec = "~/.local/bin/catloop.sh";
          spacing = 1;
          format = "{}";
          tooltip = true;
        };

        # Icon status: text labels looked bad twice (plain, then two-tone).
        # Glyphs come from the nerd-patched Monocraft, same family as the text.
        "network#wifi" = {
          interface = "wlan0";
          format-linked = "eth";
          format-ethernet = "eth";
          format-disconnected = "wifi off";
          format-wifi = " {signalStrength}%";
          tooltip-format = "{essid}";
          on-click = "/home/${username}/.local/bin/wifi-menu";
        };

        pulseaudio = {
          format = "{icon} {volume}%";
          format-icons = [ "" "" "" ];
          format-muted = " muted";
          on-click = "exec ~/.local/bin/audio-menu input";
          on-click-right = "exec ~/.local/bin/audio-menu output";
          on-click-middle = "exec swayosd-client --output-volume=mute-toggle";
        };

        # Battery % doubles as the power plan picker: clicking it opens the
        # fuzzel power-menu (watt / net.hadess.PowerProfiles on D-Bus).
        battery = {
          format = "{icon} {capacity}%";
          format-icons = [ "" "" "" "" "" ];
          format-time = "{H}h{M}m";
          tooltip-format = "{time}\\nClick to pick power plan";
          on-click = "exec ~/.local/bin/power-menu";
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
      ''
      + (builtins.readFile ./files/.config/waybar/base.css);
    };

    hyprlock = {
      enable = true;

      # Layout from xeji01/hyprstellar/hyprlock.conf. The @...@ tokens are
      # filled with this rice's Stylix palette and wallpaper; fonts are
      # Monocraft (set in the dotfile itself) to match everything else.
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

    # Kept as a fallback; the keybind and idle daemon use hyprlock now.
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

    # Load Hyprspace during config parse so its Lua API (hl.plugin.overview.*)
    # is available to binds. With configType = "lua", the `plugins` option
    # renders hl.plugin.load(...) before settings, so plugin dispatchers work.
    # hyprgrass (touchscreen gestures) is built against this exact Hyprland
    # (see pkgs/hyprgrass.nix) — version mismatches crash the compositor.
    plugins = [
      pkgs.Hyprspace
      pkgs.hyprgrass
    ];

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
        # hyprgrass: docs recommend cranking sensitivity up from 1.0 on
        # direct-touch screens (laptop touchscreens).
        plugin = {
          hyprgrass = {
            sensitivity = 4.0;

            # New hyprgrass for Hyprland 0.57 dropped
            # resize_on_border_long_press; do not set it here.
          };
        };

        # Stock Hyprland touch handling (no plugin): the 3-finger horizontal
        # gesture above also fires from the touchscreen. Integer, not bool —
        # the config value is an int. It must live under `config`, because a
        # top-level `gestures` key gets render-prefix-matched to hl.gestures()
        # (which doesn't exist in 0.56.2); under `config` it becomes
        # hl.config({ gestures = { workspace_swipe_touch = 1 } }).
        gestures = {
          workspace_swipe_touch = 1;
        };

        # Single source of truth for decoration (the host-file mkForce
        # override was removed). Values are the ones that were live.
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

          active_opacity = 0.85;
          inactive_opacity = 0.80;
          rounding = 1;
        };

        dwindle = {
          smart_split = false;
          smart_resizing = true;
        };

        misc = {
          disable_hyprland_logo = true;
          disable_splash_rendering = true;
        };

        xwayland = {
          force_zero_scaling = true;
        };

        general = {
          border_size = 4;
          gaps_in = 1;
          gaps_out = 1;
          layout = "dwindle";

          # Inactive border intentionally stays stylix base03 (#7f7f7f):
          # the darker base01 frame looked worse.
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
            # false = software button areas, so a physical press in the
            # bottom-right corner is a right click. Two-finger tap still
            # right-clicks via tap_to_click. (true = clickfinger: presses
            # are read by finger count and the corner zones are disabled.)
            clickfinger_behavior = false;
            disable_while_typing = false;
            natural_scroll = true;
            tap_to_click = true;
          };
        };
      };

      # kitty restores the state of the last closed window (part of
      # remember_window_size, on by default). After a maximized/fullscreen
      # kitty gets closed, ~/.cache/kitty/main.json caches "maximized" and
      # every new terminal sends xdg set_maximized at map — which Hyprland
      # 0.56's rewritten maximize handling turns into "move to the other
      # monitor's active workspace + apply fullscreen". Ignore those
      # requests from terminals entirely (upstream ships the same rule for
      # all apps in example/hyprland.lua).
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

        # DeltaTune now-playing overlay: no border/shadow/blur around the words,
        # never steal focus from the working window when a track changes, and
        # stay visible on every workspace (pin, floating-only).
        {
          name = "deltatune-overlay";
          match = {
            title = "^DeltaTune$";
          };
          decorate = false;
          float = true;
          pin = true;
          no_focus = true;
          no_shadow = true;
          no_blur = true;
          no_anim = true;
        }

      ];

      # Glassy surfaces: blur whatever is behind the SwayNC control center, the
      # floating notification cards and the waybar (the CSS supplies the
      # translucent tint).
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

      # 3-finger horizontal swipe switches workspaces
      # (replaces the removed gestures.workspace_swipe option)
      gesture = [
        {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        }
      ];

      # hyprgrass touchscreen gestures. The quoted key renders as
      # hl.plugin.hyprgrass.bind({...}) in hyprland.lua (the Home Manager
      # Lua backend maps every settings key to hl.<key>(...)).
      "plugin.hyprgrass.bind" = [
        # Press-and-hold a window (~400ms), then drag: moves it around its
        # workspace — tiled windows swap tiles, floating ones follow the
        # finger. Same as SUPER + left-drag with the trackpad/mouse.
        {
          pattern = {
            kind = "longpress";
            fingers = 1;
          };
          action = lib.generators.mkLuaInline "hl.dsp.window.drag()";
          mouse = true;
        }

        # Two-finger press-and-hold, then drag: resize the window
        # (equivalent of SUPER + right-drag).
        {
          pattern = {
            kind = "longpress";
            fingers = 2;
          };
          action = lib.generators.mkLuaInline "hl.dsp.window.resize()";
          mouse = true;
        }

        # Swipe from the bottom edge upward: Hyprspace overview
        # (phone-like home gesture; waybar buttons still tap fine).
        {
          pattern = {
            kind = "edge";
            origin = "down";
            direction = "up";
          };
          action = lib.generators.mkLuaInline "function() hl.plugin.overview.toggle() end";
        }

        # Three-finger tap: toggle fullscreen (video on a convertible).
        {
          pattern = {
            kind = "tap";
            fingers = 3;
          };
          action = lib.generators.mkLuaInline ''hl.dsp.window.fullscreen_state({internal = 1, client = 1, action = "toggle"})'';
        }

        # Four-finger tap: kill the focused window (deliberately awkward).
        {
          pattern = {
            kind = "tap";
            fingers = 4;
          };
          action = lib.generators.mkLuaInline "hl.dsp.window.kill()";
        }

        # Two-finger pinch out: toggle fullscreen.
        {
          pattern = {
            kind = "pinch";
            fingers = 2;
            direction = "pinchout";
          };
          action = lib.generators.mkLuaInline ''hl.dsp.window.fullscreen_state({internal = 1, client = 1, action = "toggle"})'';
        }
      ];

      on = [
        {
          _args = [
            "hyprland.start"
            (lib.generators.mkLuaInline ''
              function()
                -- Activate the systemd user session. Without this
                -- graphical-session.target never comes up, so anything bound
                -- to it stays dead: xdg-desktop-portal (which additionally has
                -- Requisite=graphical-session.target, hence "Could not
                -- activate remote peer" errors), gvfs, gnome-keyring, and the
                -- hyprpaper/swayosd/cliphist services.
                hl.exec_cmd("systemctl --user start nixos-fake-graphical-session.target")
                hl.exec_cmd("waybar")
                hl.exec_cmd("swayidle -w before-sleep 'lock' lock 'lock' after-resume 'hyprctl dispatch dpms off; sleep 1; hyprctl dispatch dpms on'")
                hl.exec_cmd("blueman-applet")
                -- hyprpaper, swayosd and the two cliphist watchers start as
                -- systemd user services via graphical-session.target instead
                -- of exec_cmd (same commands, but proper stop/restart/logs and
                -- no double instances).
              end
            '')
          ];
        }
      ];

      bind = [
        # workspace overview (Hyprspace)
        {
          _args = [
            "SUPER + grave"
            (lib.generators.mkLuaInline "function() hl.plugin.overview.toggle() end")
          ];
        }

        {
          _args = [
            "SUPER + RETURN"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("kitty")'')
          ];
        }

        {
          _args = [
            "SUPER + SPACE"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("anyrun")'')
          ];
        }

        # cycle keyboard layouts (us <-> gr, see kb_layout above)
        {
          _args = [
            "SUPER + SHIFT + SPACE"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("hyprctl switchxkblayout all next")'')
          ];
        }

        {
          _args = [
            "SUPER + W"
            # close lets the app save or hide (Crypt); kill lost Crypt's state.
            (lib.generators.mkLuaInline "hl.dsp.window.close()")
          ];
        }

        {
          _args = [
            "SUPER + E"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("thunar")'')
          ];
        }

        # SUPER + ALT + T: toggle touchscreen (palm rejection while inking)
        {
          _args = [
            "SUPER + ALT + T"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("touch-toggle")'')
          ];
        }

        {
          _args = [
            "SUPER + B"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("helium")'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + B"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("librewolf")'')
          ];
        }

        {
          _args = [
            "SUPER + CTRL + SHIFT + W"
            (lib.generators.mkLuaInline "hl.dsp.exit()")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + V"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("protonvpn-app")'')
          ];
        }

        {
          _args = [
            "SUPER + H"
            (lib.generators.mkLuaInline ''hl.dsp.focus({direction ="left"})'')
          ];
        }
        {
          _args = [
            "SUPER + J"
            (lib.generators.mkLuaInline ''hl.dsp.focus({direction ="up"})'')
          ];
        }
        {
          _args = [
            "SUPER + K"
            (lib.generators.mkLuaInline ''hl.dsp.focus({direction = "down"})'')
          ];
        }

        {
          _args = [
            "SUPER + L"
            (lib.generators.mkLuaInline ''hl.dsp.focus({direction ="right"})'')
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + H"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({direction ="left"})'')
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + J"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({direction ="down"})'')
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + L"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({direction ="right"})'')
          ];
        }

        # screenshots
        {
          _args = [
            "SUPER + S"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("grimblast copy screen")'')
          ];
        }

        {
          _args = [
            "SUPER + CTRL + S"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("grimblast save screen")'')
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + S"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("grimblast copy area")'')
          ];
        }

        {
          _args = [
            "SUPER + CTRL + SHIFT + S"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("grimblast save area")'')
          ];
        }

        # lock screen (hyprlock)
        {
          _args = [
            "SUPER + CTRL + L"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("lock")'')
          ];
        }

        # clipboard history: wipe (SHIFT) / pick with anyrun's stdin plugin
        {
          _args = [
            "SUPER + SHIFT + C"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("cliphist wipe")'')
          ];
        }

        {
          _args = [
            "SUPER + C"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("clip-picker")'')
          ];
        }

        # media keys
        {
          _args = [
            "XF86MonBrightnessDown"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("swayosd-client --brightness=lower")'')
          ];
        }

        {
          _args = [
            "XF86MonBrightnessUp"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("swayosd-client --brightness=raise")'')
          ];
        }

        {
          _args = [
            "XF86AudioLowerVolume"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("swayosd-client --output-volume=lower")'')
          ];
        }

        {
          _args = [
            "XF86AudioRaiseVolume"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("swayosd-client --output-volume=raise")'')
          ];
        }

        {
          _args = [
            "XF86AudioMute"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("swayosd-client --output-volume=mute-toggle")'')
          ];
        }

        {
          _args = [
            "SUPER + P"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("hyprpicker -al")'')
          ];
        }

        {
          _args = [
            "SUPER + F"
            (lib.generators.mkLuaInline "hl.dsp.window.fullscreen_state({internal = 1, client = 1, action = \"toggle\"})")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + F"
            (lib.generators.mkLuaInline "hl.dsp.window.fullscreen_state({internal = 2, client = 2, action = \"toggle\"})")
          ];
        }

        # groups (native hyprland, shown as tabs)
        {
          _args = [
            "SUPER + SHIFT + T"
            (lib.generators.mkLuaInline "hl.dsp.group.toggle()")
          ];
        }

        {
          _args = [
            "SUPER + T"
            (lib.generators.mkLuaInline "hl.dsp.group.next()")
          ];
        }

        # NOTE: SUPER+D once toggled group.prev here too, but vesktop owns
        # SUPER+D (below) and group.prev already lives on SUPER+TAB.

        # focus / move between nodes
        {
          _args = [
            "SUPER + left"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"left\" })")
          ];
        }

        {
          _args = [
            "SUPER + right"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"right\" })")
          ];
        }

        {
          _args = [
            "SUPER + up"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"up\" })")
          ];
        }

        {
          _args = [
            "SUPER + down"
            (lib.generators.mkLuaInline "hl.dsp.focus({ direction = \"down\" })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + left"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ direction = \"left\" })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + right"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ direction = \"right\" })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + up"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ direction = \"up\" })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + down"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ direction = \"down\" })")
          ];
        }

        # move window between screens
        {
          _args = [
            "SUPER + CTRL + SHIFT + left"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ direction = \"left\" })")
          ];
        }

        {
          _args = [
            "SUPER + CTRL + SHIFT + right"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ direction = \"right\" })")
          ];
        }

        # resize window (no mouse)
        {
          _args = [
            "SUPER + CTRL + left"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = -40, y = 0, relative = true })")
          ];
        }

        {
          _args = [
            "SUPER + CTRL + right"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = 40, y = 0, relative = true })")
          ];
        }

        {
          _args = [
            "SUPER + CTRL + up"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = 0, y = -40, relative = true })")
          ];
        }

        {
          _args = [
            "SUPER + CTRL + down"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = 0, y = 40, relative = true })")
          ];
        }

        {
          _args = [
            "SUPER + O"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("kitty opencode")'')
          ];
        }

        {
          _args = [
            "SUPER + D"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("vesktop")'')
          ];
        }

        {
          _args = [
            "SUPER + N"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("kitty nvim")'')
          ];
        }

        # notification center (swaync); SUPER+N is already nvim
        {
          _args = [
            "SUPER + SHIFT + N"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("swaync-client -t -sw")'')
          ];
        }

        {
          _args = [
            "SUPER + V"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("codium")'')
          ];
        }

        {
          _args = [
            "SUPER + Z"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("zeditor --existing")'')
          ];
        }

        {
          _args = [
            "ALT + S"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("$HOME/.local/share/spotify/spotify")'')
          ];
        }
        {
          _args = [
            "SUPER + I"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("idea")'')
          ];
        }

        # tab navigation
        {
          _args = [
            "SUPER + TAB"
            (lib.generators.mkLuaInline "hl.dsp.group.prev()")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + TAB"
            (lib.generators.mkLuaInline "hl.dsp.group.next()")
          ];
        }

        {
          _args = [
            "SUPER + M"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = \"empty\" })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + E"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("kitty yazi")'')
          ];
        }

        {
          _args = [
            "SUPER + 1"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 1 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 1"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 1, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 2"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 2 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 2"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 2, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 3"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 3 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 3"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 3, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 4"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 4 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 4"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 4, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 5"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 5 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 5"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 5, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 6"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 6 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 6"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 6, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 7"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 7 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 7"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 7, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 8"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 8 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 8"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 8, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 9"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 9 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 9"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 9, follow = false })")
          ];
        }

        {
          _args = [
            "SUPER + 0"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 10 })")
          ];
        }

        {
          _args = [
            "SUPER + SHIFT + 0"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 10, follow = false })")
          ];
        }

        # mouse binds (old bindm)
        {
          _args = [
            "SUPER + mouse:272"
            (lib.generators.mkLuaInline "hl.dsp.window.drag()")
            { mouse = true; }
          ];
        }

        {
          _args = [
            "SUPER + mouse:273"
            (lib.generators.mkLuaInline "hl.dsp.window.resize()")
            { mouse = true; }
          ];
        }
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
