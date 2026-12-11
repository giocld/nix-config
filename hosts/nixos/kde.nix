# KDE Plasma 6 session, available next to Hyprland from tuigreet (F3).
#
# The Liquid Glass look comes from the kwin-effects-glass plugin plus Panel
# Colorizer; per-user config lives in home/kde.nix. Nothing here touches the
# Hyprland, app or hardware configuration.
{
  lib,
  pkgs,
  liquidglass-widgets,
  panel-opacity,
  sumac-icons,
  ...
}:

{
  services.desktopManager.plasma6.enable = true;

  # KDE-only UI fonts. stylix still owns Hyprland's Monocraft setup.
  fonts.packages = with pkgs; [
    inter
    jetbrains-mono
  ];

  # configuration.nix deliberately turns speech-dispatcher off; Plasma's orca
  # module turns it on. Keep the existing system choice.
  services.speechd.enable = lib.mkForce false;

  # Plasma defaults this on, but configuration.nix uses Watt (which exposes
  # the same net.hadess.PowerProfiles D-Bus interface) and the two conflict.
  services.power-profiles-daemon.enable = lib.mkForce false;

  # No sleep anywhere: logind ignores suspend/hibernate keys and systemd
  # refuses suspend/hibernate requests. Plasma's idle settings are in
  # home/kde.nix.
  services.logind.settings.Login = {
    HandleSuspendKey = "ignore";
    HandleSuspendKeyLongPress = "ignore";
    HandleHibernateKey = "ignore";
    HandleHibernateKeyLongPress = "ignore";
  };

  systemd.sleep.settings.Sleep = {
    AllowSuspend = "no";
    AllowHibernation = "no";
    AllowHybridSleep = "no";
    AllowSuspendThenHibernate = "no";
  };

  environment.systemPackages = with pkgs; [
    # Expose share/wayland-sessions/plasma.desktop to tuigreet's session list.
    kdePackages.plasma-workspace.sessions

    # Rounded, translucent Plasma style + matching Aurorae decoration.
    utterly-round-plasma-style

    # Icons that matched the earlier glass pass.
    papirus-icon-theme
    sumac-icons

    # Windows 11-style snap zones (KWin script).
    kdePackages.kzones

    # Keeps Plasma panels at 82% opacity (lighter glass bars).
    panel-opacity

    # Reads the active KWin window caption for the top-bar app name.
    kdotool

    # Dedicated window-corner masking (works on top of the glass blur).
    kde-rounded-corners

    # The matching liquid-glass application style and window decoration.
    glass-qt6

    # KWin effect: blur + refraction + edge lighting (Plasma 6.8 build).
    kwin-glass

    # Panel/dock styling and the widgets used by home/kde.nix.
    plasma-panel-colorizer
    plasma-panel-spacer-extended
    application-title-bar
    plasmusic-toolbar
    plasma-applet-commandoutput

    # macOS-style glass widgets (clock, music, calendar, weather, timer...).
    liquidglass-widgets
  ];
}
