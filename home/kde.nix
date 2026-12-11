# KDE Plasma 6 (Liquid Glass) user configuration.
#
# Colours are generated from the same stylix Solitude Dark palette Hyprland
# uses, so KDE doesn't introduce a second colour scheme. The glass material
# comes from kwin-effects-glass + Panel Colorizer (packaged in
# hosts/nixos/kde.nix); panel/widget layout is declarative here.
{
  config,
  lib,
  pkgs,
  assets,
  inputs,
  ...
}:

let
  inherit (config.lib.stylix) colors;

  schemeSlug = "SolitudeDark";

  rgb =
    name:
    "${toString colors."${name}-rgb-r"},${toString colors."${name}-rgb-g"},${
      toString colors."${name}-rgb-b"
    }";

  section =
    name: attrs:
    "[${name}]\n"
    + lib.concatStringsSep "\n" (lib.mapAttrsToList (key: value: "${key}=${toString value}") attrs);

  baseColors = {
    BackgroundAlternate = rgb "base01";
    BackgroundNormal = rgb "base00";
    DecorationFocus = rgb "base0D";
    DecorationHover = rgb "base0D";
    ForegroundActive = rgb "base05";
    ForegroundInactive = rgb "base03";
    ForegroundLink = rgb "base0D";
    ForegroundNegative = rgb "base08";
    ForegroundNeutral = rgb "base0A";
    ForegroundNormal = rgb "base05";
    ForegroundPositive = rgb "base0B";
    ForegroundVisited = rgb "base0E";
  };

  colorscheme = lib.concatStringsSep "\n" [
    (section "General" {
      ColorScheme = schemeSlug;
      Name = "Solitude Dark";
    })

    (section "ColorEffects:Disabled" {
      Color = "56,56,56";
      ColorAmount = 0;
      ColorEffect = 0;
      ContrastAmount = 0.65;
      ContrastEffect = 1;
      IntensityAmount = 0.1;
      IntensityEffect = 2;
    })

    (section "ColorEffects:Inactive" {
      ChangeSelectionColor = "true";
      Color = "112,111,110";
      ColorAmount = 0.025;
      ColorEffect = 2;
      ContrastAmount = 0.1;
      ContrastEffect = 2;
      Enable = "false";
      IntensityAmount = 0;
      IntensityEffect = 0;
    })

    (section "Colors:Window" baseColors)
    (section "Colors:View" baseColors)
    (section "Colors:Button" baseColors)
    (section "Colors:Complementary" baseColors)
    (section "Colors:Header" baseColors)
    (section "Colors:Tooltip" baseColors)

    (section "Colors:Selection" (
      baseColors
      // {
        BackgroundNormal = rgb "base0D";
        BackgroundAlternate = rgb "base0D";
        ForegroundNormal = rgb "base00";
        ForegroundActive = rgb "base00";
        ForegroundInactive = rgb "base03";
        ForegroundLink = rgb "base00";
        ForegroundVisited = rgb "base00";
      }
    ))

    (section "WM" {
      activeBackground = rgb "base00";
      activeBlend = rgb "base0A";
      activeForeground = rgb "base05";
      inactiveBackground = rgb "base00";
      inactiveBlend = rgb "base03";
      inactiveForeground = rgb "base05";
    })
  ];

  panelPreset =
    (builtins.fromJSON (builtins.readFile ./kde/panel-colorizer-dock.json)).globalSettings;

  mkGlassPanel =
    color: alpha: radius:
    lib.recursiveUpdate panelPreset {
      panel.normal = {
        enabled = true;
        blurBehind = true;

        backgroundColor = {
          enabled = true;
          sourceType = 0;
          custom = color;
          alpha = alpha;
        };

        radius.enabled = true;
        radius.corner = {
          topLeft = radius;
          topRight = radius;
          bottomRight = radius;
          bottomLeft = radius;
        };

        margin.enabled = true;
        margin.side = {
          left = 4;
          right = 4;
          top = 4;
          bottom = 4;
        };

        padding.enabled = true;
        padding.side = {
          left = 2;
          right = 2;
          top = 2;
          bottom = 2;
        };

        border.enabled = true;
        border.width = 1;
        border.color.alpha = 0.3;

        shadow.background.enabled = true;
        shadow.background.size = 14;
        shadow.background.color.alpha = 0.35;
      };

      widgets.normal.foregroundColor = {
        enabled = true;
        alpha = 1;
        systemColor = "textColor";
        systemColorSet = "View";
      };

      nativePanel.background = {
        enabled = true;
        opacity = 0;
        shadow = false;
      };
    };

  # Light glass overlay for the top panel only. Keeps the previous
  # Utterly-Round bar but raises its background lightness.
  topGlass = {
    plasmaPanelColorizer = {
      general = {
        enable = true;
        hideWidget = true;
      };

      panelBackground = {
        originalBackground = {
          hide = true;
          opacity = 0;
        };

        customBackground = {
          enable = true;
          colorSource = "custom";
          customColor = colors.withHashtag.base04;
          opacity = 0.5;
          radius = 40;

          outline = {
            colorSource = "system";
            system = {
              color = "text";
              colorSet = "view";
            };
            opacity = 0.3;
            width = 1;
          };

          shadow = {
            color = "#000000";
            size = 12;
            horizontalOffset = 0;
            verticalOffset = 1;
          };
        };
      };

      layout = {
        enable = true;
        backgroundMargin = {
          vertical = 4;
          horizontal = 4;
          spacing = 2;
        };
      };

      textAndIcons = {
        enable = true;
        colors = {
          source = "system";
          system = {
            color = "text";
            colorSet = "view";
          };
          opacity = 1;
        };
      };
    };
  };

  colorizerWidget = settings: {
    plasmaPanelColorizer = {
      general = {
        enable = true;
        hideWidget = true;
      };

      settings.General = {
        isEnabled = true;
        hideWidget = true;
        lastPreset = "Liquid Glass";
        globalSettings = builtins.toJSON settings;
      };
    };
  };

  # The reference liquid look needs a dark backdrop: at 7-35% tint the bar
  # vanishes against the bright Solitude wallpaper. Keep the same image but
  # darken it, so the frosted panels read as glass instead of disappearing.
  darkWallpaper =
    pkgs.runCommand "solitude-darkened.png"
      {
        nativeBuildInputs = [ pkgs.imagemagick ];
      }
      ''
        magick ${assets.solitude} -fill '#0e1012' -colorize 45% $out
      '';

in
{
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

  # Installed to ~/.local/share/color-schemes; plasma-manager selects it.
  xdg.dataFile."color-schemes/${schemeSlug}.colors".text = colorscheme;

  # Kitty's desktop entry has Icon=kitty, which Papirus doesn't ship (hence
  # the question-mark dock icon). A launcher-only override fixes the icon
  # without touching Kitty's own config.
  xdg.dataFile."applications/kitty-terminal.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Kitty
    Exec=kitty
    Icon=utilities-terminal
    Terminal=false
    Categories=System;TerminalEmulator;
    StartupWMClass=kitty
  '';

  # The old user-local Spotify desktop file points at a deleted
  # ~/.local/share/spotify/spotify. Pin the Nix-installed package instead.
  xdg.dataFile."applications/spotify-gio.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Spotify
    Exec=spotify %U
    Icon=spotify-client
    Terminal=false
    Categories=AudioVideo;Audio;Player;
    StartupWMClass=spotify
    TryExec=spotify
  '';

  # Zed/Vesktop's packaged desktop files use bare icon names that Colloid
  # doesn't ship; use the names it does ship.
  xdg.dataFile."applications/zed-gio.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Zed
    Exec=zeditor %U
    Icon=dev.zed.Zed
    Terminal=false
    Categories=Development;TextEditor;
    StartupWMClass=dev.zed.Zed
  '';

  xdg.dataFile."applications/vesktop-gio.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Vesktop
    Exec=vesktop %U
    Icon=dev.vencord.Vesktop
    Terminal=false
    Categories=Network;InstantMessaging;
    StartupWMClass=vesktop
  '';

  # Helium has no icon in Colloid; use the Chromium icon (it is Chromium-based).
  xdg.dataFile."applications/helium-gio.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Helium
    Exec=helium %U
    Icon=chromium
    Terminal=false
    Categories=Network;WebBrowser;
    StartupWMClass=helium
  '';

  programs.plasma = {
    enable = true;

    # Keep plasma-manager's hands off settings it doesn't manage.
    overrideConfig = false;
    immutableByDefault = false;

    workspace = {
      colorScheme = schemeSlug;
      # Rounded, translucent Plasma style (follows Solitude Dark) and its
      # matching Aurorae window decoration.
      theme = "Utterly-Round";
      windowDecorations = {
        library = "org.kde.glass";
        theme = "";
      };
      widgetStyle = "glass";
      iconTheme = "Papirus-Dark";
      cursor = {
        theme = "breeze_cursors";
        size = 24;
      };
      wallpaper = assets.solitude;
      wallpaperFillMode = "preserveAspectCrop";
    };

    # KDE-only fonts. The Hyprland/stylix font stays Monocraft.
    fonts = {
      general = {
        family = "Inter";
        pointSize = 10;
      };
      fixedWidth = {
        family = "JetBrains Mono";
        pointSize = 10;
      };
      small = {
        family = "Inter";
        pointSize = 9;
      };
      toolbar = {
        family = "Inter";
        pointSize = 9;
      };
      menu = {
        family = "Inter";
        pointSize = 10;
      };
      windowTitle = {
        family = "Inter";
        pointSize = 9;
      };
    };

    # No idle suspend/blank/dim and no automatic screen locking. The machine
    # does not resume reliably from s2idle, and a desktop session shouldn't
    # put itself to sleep.
    powerdevil = {
      AC = {
        autoSuspend.action = "nothing";
        turnOffDisplay.idleTimeout = "never";
        dimDisplay.enable = false;
        whenLaptopLidClosed = "doNothing";
      };
      battery = {
        autoSuspend.action = "nothing";
        turnOffDisplay.idleTimeout = "never";
        dimDisplay.enable = false;
        whenLaptopLidClosed = "doNothing";
      };
      lowBattery = {
        autoSuspend.action = "nothing";
        turnOffDisplay.idleTimeout = "never";
        dimDisplay.enable = false;
        whenLaptopLidClosed = "doNothing";
      };
    };

    kscreenlocker = {
      autoLock = false;
      timeout = 0;
      lockOnStartup = false;
      lockOnResume = false;
    };

    # Windows-like keyboard tiling. Top/bottom halves move to Shift+Up/Down so
    # Meta+Up/Down behave like Windows (maximize / minimize).
    shortcuts.kwin = {
      "Window Quick Tile Left" = "Meta+Left";
      "Window Quick Tile Right" = "Meta+Right";
      "Window Maximize" = "Meta+Up";
      "Window Minimize" = "Meta+Down";
      "Window Quick Tile Top" = "Meta+Shift+Up";
      "Window Quick Tile Bottom" = "Meta+Shift+Down";
      "Edit Tiles" = "Meta+T";
    };

    kwin = {
      effects = {
        # Glass is a blur fork: don't run the stock blur on top of it, and
        # translucency defeats the glass shader.
        blur.enable = false;
        translucency.enable = false;
      };

      titlebarButtons.right = [
        "minimize"
        "maximize"
        "close"
      ];
    };

    configFile = {
      "kdeglobals" = {
        General.ColorScheme = schemeSlug;
        Icons.Theme = "Colloid-Gruvbox-Dark";
      };

      "kwinrc" = {
        Plugins = {
          glassEnabled = true;
          blurEnabled = false;
          translucencyEnabled = false;
          "kwin4_effect_shapecornersEnabled" = true;
          kzonesEnabled = true;
          panelopacityEnabled = true;
        };

        # KZones: drag a window to the top edge for Windows-Snap-Layouts-style
        # zone cards; edges also snap into the configured zones.
        "Script-kzones" = {
          enableZoneSelector = true;
          enableZoneOverlay = true;
          enableEdgeSnapping = true;
          edgeSnappingTriggerDistance = 10;
          rememberWindowGeometries = true;
        };

        # KDE-Rounded-Corners. Radius matches the glass effect so the blur
        # region and the window mask line up.
        "Round-Corners" = {
          Size = 12;
          InactiveCornerRadius = 12;
          UseSquircleShape = true;
          MarkWindowsTranslucent = true;
          UseNativeDecorationShadows = false;
          ShadowSize = 42;
          InactiveShadowSize = 28;
          ShadowColor = "#000000";
          ActiveShadowAlpha = 110;
          InactiveShadowAlpha = 55;
          OutlineThickness = 0;
          InactiveOutlineThickness = 0;
          SecondOutlineThickness = 0;
          InactiveSecondOutlineThickness = 0;
        };

        # kwin-effects-glass KConfig group. Values lean into refraction +
        # edge lighting while leaving the palette alone (TintColor is fully
        # transparent, so the colour scheme and wallpaper show through).
        "Effect-blurplus" = {
          BlurStrength = 14;
          BlurFinetune = 3;
          DecorationBlurStrength = 14;
          DockBlurStrength = 14;
          BlurDecorations = true;
          BlurMenus = true;
          BlurDocks = true;
          BlurNonMatching = true;
          BlurMatching = false;
          TransparentBlur = true;

          EdgeLighting = true;
          EdgeLightingDock = true;
          RimGlow = true;
          RimWidth = 14;

          Saturation = 1.3;
          Brightness = 1.0;
          Contrast = 1.0;

          RefractionStrength = 0.85;
          RefractionEdgeSize = 36;
          RefractionNormalPow = 2.0;
          RefractionRGBFringing = 0.06;
          RefractionOffsetStrength = 10;
          PhysicallyBasedRefraction = true;

          DynamicCorners = true;
          RoundCornersOfMaximizedWindows = false;
          UseDeclaredCornerRadius = false;
          TopCornerRadius = 12;
          BottomCornerRadius = 12;
          MenuCornerRadius = 14;
          DockCornerRadius = 16;

          TintColor = "#00000000";
          NoiseStrength = 2;
        };
      };
    };

    panels = [ ];

    desktop.widgets = null;

  };
}
