# KDE Plasma 6 session, available next to Hyprland from tuigreet (F3).
# Liquid Glass comes from kwin-effects-glass plus Panel Colorizer; per-user
# config lives in home/kde.nix.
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

  # KDE-only UI fonts; stylix owns the Hyprland fonts.
  fonts.packages = with pkgs; [
    inter
    jetbrains-mono
  ];

  # configuration.nix disables speechd; Plasma's orca module re-enables it.
  services.speechd.enable = lib.mkForce false;

  # Plasma enables this by default; it conflicts with Watt, which exposes the
  # same net.hadess.PowerProfiles interface.
  services.power-profiles-daemon.enable = lib.mkForce false;

  # No sleep anywhere: logind ignores the keys and systemd refuses the requests.
  # Plasma's idle settings are in home/kde.nix.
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
