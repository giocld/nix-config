# KDE Plasma 6 (Liquid Glass). Colours reuse the stylix palette so KDE does not
# add a second scheme; the glass effects and widgets live in hosts/nixos/kde.nix.
{
  config,
  lib,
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
in
{
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

  # Installed under ~/.local/share/color-schemes; plasma-manager selects it.
  xdg.dataFile."color-schemes/${schemeSlug}.colors".text = colorscheme;

  # Papirus has no Icon=kitty, hence a launcher-only override with
  # utilities-terminal; Kitty's own config stays untouched.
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

  # Override the stale user-local Spotify entry; pin the Nix package.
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

  # Zed/Vesktop ship bare icon names Colloid lacks; use the names it has.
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

  # Helium has no icon in Colloid; use the Chromium one.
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

    # Leave settings plasma-manager does not manage alone.
    overrideConfig = false;
    immutableByDefault = false;

    workspace = {
      colorScheme = schemeSlug;
      # Utterly-Round Plasma style and its matching Aurorae decoration.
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

    # KDE-only fonts; Hyprland takes its font from stylix.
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

    # No idle suspend, display blank or dim, and no auto-lock: the machine
    # does not resume reliably from s2idle.
    powerdevil =
      let
        noSleep = {
          autoSuspend.action = "nothing";
          turnOffDisplay.idleTimeout = "never";
          dimDisplay.enable = false;
          whenLaptopLidClosed = "doNothing";
        };
      in
      {
        AC = noSleep;
        battery = noSleep;
        lowBattery = noSleep;
      };

    kscreenlocker = {
      autoLock = false;
      timeout = 0;
      lockOnStartup = false;
      lockOnResume = false;
    };

    # Windows-style tiling: half tiles on Meta+Left/Right, maximize/minimize
    # on Meta+Up/Down.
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
        # Glass is a blur fork; stock blur and translucency would fight it.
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

        # KZones: drag to the top edge for Windows-style zone cards.
        "Script-kzones" = {
          enableZoneSelector = true;
          enableZoneOverlay = true;
          enableEdgeSnapping = true;
          edgeSnappingTriggerDistance = 10;
          rememberWindowGeometries = true;
        };

        # Radius matches the glass effect so blur and window mask line up.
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

        # kwin-effects-glass: refraction and edge lighting, with TintColor fully
        # transparent so the scheme and wallpaper show through.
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
