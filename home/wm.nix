{ config, lib, username, terminal, pkgs, ... }:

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

  # SUPER + ALT + D: notebook spread — left: nvim on today's note (typed),
  # right: Rnote (drawn). Both live in special:sketch, toggled as one view
  # over the browser. SUPER + ALT + C captures a drawn unit and appends it
  # as an image block into today's note (see note-capture).
  # SUPER + ALT + D: notebook spread BESIDE what you're reading — no
  # overlay, no fullscreen takeover. First press: nvim (typed) + Rnote
  # (drawn) tile onto the current workspace next to the browser (the
  # scrolling layout arranges them as columns). Press again: both windows
  # are stashed on a hidden workspace, kept alive — no kills, no data
  # loss; press again to bring them back exactly where they were.
  notebook = pkgs.writeShellScriptBin "notebook" ''
    stash="notebook-stash"
    state="''${XDG_STATE_HOME:-$HOME/.local/state}/notebook-state"
    aw=$(hyprctl activeworkspace | head -1 | sed 's/.*(\([^)]*\)).*/\1/')
    na=$(hyprctl clients | awk '/^Window/{a=$2} /class: notevim/{print a}' | head -1)
    ra=$(hyprctl clients | awk '/^Window/{a=$2} /class: com[.]github[.]flxzt[.]rnote/{print a}' | head -1)

    if [[ -z "$na" || -z "$ra" ]]; then
      mkdir -p "$HOME/notes/attachments"
      [[ -z "$na" ]] && kitty --class notevim -e nvim "$HOME/notes/$(date +%F).md" >/dev/null 2>&1 &
      [[ -z "$ra" ]] && nohup rnote >/dev/null 2>&1 &
      echo open >"$state"
      exit 0
    fi

    if [[ "$(cat "$state" 2>/dev/null)" == "stashed" ]]; then
      [[ -n "$na" ]] && hyprctl eval "hl.dsp.window.move({ window = \"$na\", workspace = \"$aw\", follow = true })" >/dev/null
      [[ -n "$ra" ]] && hyprctl eval "hl.dsp.window.move({ window = \"$ra\", workspace = \"$aw\", follow = true })" >/dev/null
      echo open >"$state"
    else
      [[ -n "$na" ]] && hyprctl eval "hl.dsp.window.move({ window = \"$na\", workspace = \"$stash\", follow = false })" >/dev/null
      [[ -n "$ra" ]] && hyprctl eval "hl.dsp.window.move({ window = \"$ra\", workspace = \"$stash\", follow = false })" >/dev/null
      echo stashed >"$state"
    fi
  '';

  # SUPER + ALT + C: capture a drawn unit — drag a rectangle with the pen
  # around the strokes; the PNG lands in attachments/ and is appended as an
  # image block to today's note, below whatever came before it.
  note-capture = pkgs.writeShellScriptBin "note-capture" ''
    dir="$HOME/notes/attachments"
    mkdir -p "$dir"
    f="$HOME/notes/$(date +%F).md"
    touch "$f"
    ts="$(date +%H%M%S)"
    if grimblast copysave area "$dir/$ts.png" >/dev/null 2>&1; then
      printf '\n![unit %s](attachments/%s.png)\n' "$ts" "$ts" >> "$f"
      notify-send -t 1200 "unit captured" "appended to $(date +%F).md"
    fi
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
    touch-toggle
    rnote
    notebook
    note-capture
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

  # Waycat font: maps the catloop.sh letters (A–E running, G–N sleeping)
  # to animated cat frames. Required for the cat to render at all.
  home.file.".local/share/fonts/Waycat.ttf" = {
    source = ./files/.local/share/fonts/Waycat.ttf;
  };

  services = {
    swayosd = {
      enable = true;
      stylePath = ./files/.config/swayosd/style.css;
    };

    dunst = {
      enable = true;

      settings = {
        global = {
          frame_width = 8;
          offset = "10x10";
        };

        # Spotify sends a "now playing" notification on every track change.
        # DeltaTune shows the current song instead, so ignore these.
        "ignore-spotify-nowplaying" = {
          appname = "Spotify";
          skip_display = true;
        };
      };
    };

    cliphist.enable = true;
  };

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
        ];

        modules-center = [
          "clock"
          "custom/cpucat"
        ];

        modules-right = [
          "network#vpn"
          "network#wifi"
          "pulseaudio"
          "battery"
          "tray"
        ];

        "hyprland/workspaces" = {
          persistent-workspaces = {
            "1" = [];
            "2" = [];
            "3" = [];
            "4" = [];
            "5" = [];
          };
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

        "network#vpn" = {
          interface = "proton0";
          format = "";
          format-disconnected = "*";
          tooltip = false;
        };

        "network#wifi" = {
          interface = "wlan0";
          format-linked = "";
          format-ethernet = "";
          format-disconnected = "";
          format-wifi = "{signalStrength}%";
          tooltip-format = "{essid}";
        };

        pulseaudio = {
          on-click = "exec ~/.local/bin/audio-menu input";
          on-click-right = "exec ~/.local/bin/audio-menu output";
          on-click-middle = "exec swayosd-client --output-volume=mute-toggle";
        };

        # Battery % doubles as the power plan picker: clicking it opens the
        # fuzzel power-menu (watt / net.hadess.PowerProfiles on D-Bus).
        battery = {
          format = "{capacity}%";
          format-time = "{H}h{M}m";
          tooltip-format = "{time}\\nClick to pick power plan";
          on-click = "exec ~/.local/bin/power-menu";
        };
      };

      style = ''        * {
          border-radius: 0px;
          border-width: 0px;
          font-weight: normal;
        }

        window#waybar {
          background-color: ${colors.base00};
          color: ${colors.base05};
          border-bottom: 1px solid ${colors.base01};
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

        #custom-cpucat {
          font-family: "Waycat", monospace;
          font-size: 32px;
          font-weight: bold;
          color: ${colors.base06};
          padding-left: 8px;
          padding-right: 8px;
        }
      '' + (builtins.readFile ./files/.config/waybar/base.css);
    };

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
      variables = [];
    };

    # Load Hyprspace during config parse so its Lua API (hl.plugin.overview.*)
    # is available to binds. With configType = "lua", the `plugins` option
    # renders hl.plugin.load(...) before settings, so plugin dispatchers work.
    plugins = [ pkgs.Hyprspace ];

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
        decoration = {
          blur = {
            enabled = true;
            passes = 2;
            size = 4;
            vibrancy = 0.1;
          };

          shadow = {
            enabled = true;

          };

          active_opacity = 0.83;
          inactive_opacity = 0.77;
          rounding = 1;
        };

        dwindle = {
          preserve_split = false;
          smart_split = true;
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
          layout = "scrolling";
        };

        animations = {
          enabled = false;
        };

        input = {
          kb_layout = "us, gr";
          repeat_rate = 30;
          repeat_delay = 300;

          touchpad = {
            clickfinger_behavior = true;
            disable_while_typing = false;
            natural_scroll = true;
            tap_to_click = false;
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
          match = { class = "^kitty$"; };
          suppress_event = "maximize";
        }
        {
          name = "suppress-kitty-fullscreen";
          match = { class = "^kitty$"; };
          suppress_event = "fullscreen";
        }

        # DeltaTune now-playing overlay: no border/shadow/blur around the words,
        # and never steal focus from the working window when a track changes.
        {
          name = "deltatune-overlay";
          match = { title = "^DeltaTune$"; };
          decorate = false;
          float = true;
          no_focus = true;
          no_shadow = true;
          no_blur = true;
          no_anim = true;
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
                hl.exec_cmd("dunst")
                hl.exec_cmd("swayidle -w before-sleep 'swaylock -fu' lock 'swaylock -fu' after-resume 'hyprctl dispatch dpms off; sleep 1; hyprctl dispatch dpms on'")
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

        {
          _args = [
            "SUPER + W"
            (lib.generators.mkLuaInline "hl.dsp.window.kill()")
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

        # SUPER + ALT + D: toggle the notebook spread over the current view
        {
          _args = [
            "SUPER + ALT + D"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("notebook")'')
          ];
        }

        # SUPER + ALT + C: capture a drawn unit into today's note
        {
          _args = [
            "SUPER + ALT + C"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("note-capture")'')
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

        # clipboard
        {
          _args = [
            "SUPER + SHIFT + C"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("cliphist wipe")'')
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

        {
          _args = [
            "SUPER + D"
            (lib.generators.mkLuaInline "hl.dsp.group.prev()")
          ];
        }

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

        {
          _args = [
            "SUPER + V"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("codium")'')
          ];
        }

        {
          _args = [
            "SUPER + Z"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("zeditor")'')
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

    defaultApplications = let
      thunar = [
        "thunar.desktop"
      ];
    in {
      "inode/directory" = thunar;
      "inode/mount-point" = thunar;
    };
  };

  home.file.".config/xfce4/helpers.rc".text = ''
    TerminalEmulator=${terminal}
    TerminalEmulatorDismissed=true
  '';

  # Recolor blueman's tray icon to match the waybar text color
  home.file.".local/share/icons/Colloid-Gruvbox-Dark/status/symbolic/blueman-tray-symbolic.svg".source = ./files/.local/share/icons/Colloid-Gruvbox-Dark/status/symbolic/blueman-tray-symbolic.svg;

  stylix.targets.waybar.enable = false;
}
