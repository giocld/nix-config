{ config, lib, pkgs, ... }:

let
  colors = config.lib.stylix.colors.withHashtag;

  pywalfox-native = pkgs.callPackage ../pkgs/pywalfox-native.nix { };
  pywalfox-extension = pkgs.callPackage ../pkgs/pywalfox-extension.nix { };

  pywalfox-manifest = builtins.toJSON {
    name = "pywalfox";
    description = "Pywalfox native messaging host";
    path = "${pywalfox-native}/bin/pywalfox";
    type = "stdio";
    allowed_extensions = [ "pywalfox@frewacom.org" ];
  };

  # Pywalfox reads pywal's cache file. Feed it the active Stylix palette so
  # the browser theme follows the rice instead of an unrelated pywal scheme.
  pywal-colors = {
    wallpaper = toString config.stylix.image;
    alpha = "100";
    special = {
      background = colors.base00;
      foreground = colors.base05;
      cursor = colors.base05;
    };
    colors = {
      color0 = colors.base00;
      color1 = colors.base08;
      color2 = colors.base0B;
      color3 = colors.base0A;
      color4 = colors.base0D;
      color5 = colors.base0E;
      color6 = colors.base0C;
      color7 = colors.base05;
      color8 = colors.base03;
      color9 = colors.base08;
      color10 = colors.base0B;
      color11 = colors.base0A;
      color12 = colors.base0D;
      color13 = colors.base0E;
      color14 = colors.base0C;
      color15 = colors.base07;
    };
  };
in
{
  programs = {
    nixcord = {
      enable = true;

      discord = {
        enable = false;
      };

      vesktop = {
        enable = true;
      };

      config = {
        # nixcord generates ~/.config/vesktop/themes/stylix.theme.css from the
        # stylix palette automatically — filename must match exactly.
        enabledThemes = lib.mkForce [ "stylix.theme.css" ];
        plugins = {
          gifPaste = {
            enable = true;
          };

          fakeNitro = {
            enable = true;
          };

          fixCodeblockGap = {
            enable = true;
          };
        };

        useQuickCss = true;
        disableMinSize = true;
      };
    };

    yt-dlp.enable = true;

    mpv = {
      enable = true;

      config = {
        background = "color";
        background-color = lib.mkDefault colors.base00;
      };
    };

    imv = {
      enable = true;

      settings = {
        options = {
          background = colors.base00;
        };
      };
    };

    zathura.enable = true;

    librewolf = {
      enable = true;

      profiles.default = {
        isDefault = true;

        # Fuji Fox (xeji01/fujifox), retargeted from Space Grotesk to
        # Monocraft so the browser matches the rest of the rice.
        userChrome = builtins.readFile ./files/.config/librewolf/userChrome.css;

        settings = {
          # LibreWolf's defaults are strict; loosen the ones that break sites.
          "webgl.disabled" = false;

          # Fuji Fox requirements: load userChrome.css and start in compact
          # density (the toolbar layout itself is still set in Customize).
          "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
          "browser.compactmode.show" = true;
          "browser.uidensity" = 1;
          "extensions.autoDisableScopes" = 0;

          # LibreWolf's mozilla.cfg sets defaultPref("signon.rememberSignons",
          # false) and defaultPref("signon.autofillForms", false), so the
          # password manager is off out of the box. User prefs win over those
          # defaults: prompt to save logins, and fill them in on return.
          "signon.rememberSignons" = true;
          "signon.autofillForms" = true;
        };
      };
    };
  };

  # Stylix only wires font prefs into profiles declared here; it leaves
  # userChrome alone unless firefoxGnomeTheme is enabled.
  stylix.targets.librewolf.profileNames = [ "default" ];

  # hyprlock/swaync are styled by the Hyprstellar dotfiles in wm.nix. Stylix's
  # generated blocks would fight them (hyprlock only honours the first
  # background/input-field block, which silently dropped the custom blur).
  stylix.targets.hyprlock.enable = false;
  stylix.targets.swaync.enable = false;

  home.packages = with pkgs; [
    localsend
    spotify
    spicetify-cli
    stremio-linux-shell
    yazi
    bc
    xxd
    libreoffice
    # Run AppImages on NixOS: supplies libfuse.so.2 + the ELF libs the
    # bundle expects. Usage: appimage-run ./foo.AppImage
    appimage-run
    # Runtime for Java games: `java -jar foo.jar`
    jdk
    pywalfox-native
  ];

  # LibreWolf native-messaging manifests. LibreWolf uses its own data dir;
  # Firefox (and some versions) look in ~/.mozilla, so install both.
  home.file.".librewolf/native-messaging-hosts/pywalfox.json".text = pywalfox-manifest;
  home.file.".mozilla/native-messaging-hosts/pywalfox.json".text = pywalfox-manifest;

  # Drop the signed XPI straight into the existing profile extensions dir so
  # HM never replaces the directory (uBlock lives there).
  home.file.".librewolf/default/extensions/pywalfox@frewacom.org.xpi" = {
    source = "${pywalfox-extension}/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/pywalfox@frewacom.org.xpi";
    force = true;
  };

  # pywal cache consumed by the Pywalfox native host.
  home.file.".cache/wal/colors.json".text = builtins.toJSON pywal-colors;

  # Tell the native host where LibreWolf keeps profiles.ini so it stops looking
  # in ~/.mozilla/firefox (only needed for the optional Pywalfox CSS controls).
  home.file.".config/pywalfox/config.json".text = builtins.toJSON {
    profile_path = "${config.home.homeDirectory}/.librewolf";
  };

  # Launcher entry pointing at the spicetify-patched copy
  # (the packaged desktop file execs the read-only store binary).
  home.file.".local/share/applications/spotify.desktop" = {
    text = ''
      [Desktop Entry]
      Name=Spotify
      Comment=Play music with the spicetify-patched client
      Exec=${config.home.homeDirectory}/.local/bin/spotify %U
      Icon=spotify
      Type=Application
      Terminal=false
      Categories=AudioVideo;Audio;Player;
    '';
  };

  # ZCode rewrites this entry on every start, pointing Exec at the raw
  # AppImage. That can't self-mount on NixOS (no libfuse.so.2), so the
  # launcher silently does nothing. ZCode (via appimage-run) manages to
  # replace the store symlink anyway, so force = true reclaims the path
  # on every activation instead of dying on a backup collision.
  home.file.".local/share/applications/zcode.desktop" = {
    force = true;
    text = ''
      [Desktop Entry]
      Name=ZCode
      Comment=ZCode Desktop App
      Exec=${pkgs.appimage-run}/bin/appimage-run ${config.home.homeDirectory}/Downloads/ZCode-3.14.4-linux-x64.AppImage %U
      Icon=zcode
      Type=Application
      Terminal=false
      StartupWMClass=ZCode
      Categories=Development;
      MimeType=x-scheme-handler/zcode;
    '';
  };

  home.file.".local/bin/spicetify-setup.sh" = {
    source = ./files/.local/bin/spicetify-setup.sh;
    executable = true;
  };

  # Rebuild the patched Spotify copy when it is missing or was patched from a
  # different store Spotify, then exec it.
  home.file.".local/bin/spotify" = {
    executable = true;
    text = ''
      #!/usr/bin/env bash
      set -euo pipefail

      DEST="$HOME/.local/share/spotify"
      SRC=$(dirname "$(readlink -f "${pkgs.spotify}/bin/spotify")")
      STAMP="$DEST/.patched-store"

      if [ ! -x "$DEST/.spotify-wrapped" ] || [ "$(cat "$STAMP" 2>/dev/null || true)" != "$SRC" ]; then
          if command -v notify-send >/dev/null 2>&1; then
              notify-send -a Spotify "Rebuilding spicetified Spotify" \
                  "Patching the updated client; first launch can take a minute." || true
          fi
          PATH=${pkgs.spotify}/bin:${pkgs.spicetify-cli}/bin:$PATH \
              "$HOME/.local/bin/spicetify-setup.sh" >&2
      fi

      exec "$DEST/spotify" "$@"
    '';
  };

  # spicetify writes state into its config dir, so seed a writable copy once.
  home.activation.seedSpicetify = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ ! -e "$HOME/.config/spicetify" ]; then
      mkdir -p "$HOME/.config"
      cp -aL ${./files/.config/spicetify} "$HOME/.config/spicetify"
      chmod -R u+w "$HOME/.config/spicetify"
    fi
  '';

  # yazi + custom "vague" flavor (colors mirror the Zed Vague theme)
  home.file.".config/yazi/theme.toml" = {
    source = ./files/.config/yazi/theme.toml;
  };
  home.file.".config/yazi/flavors/vague.yazi/flavor.toml" = {
    source = ./files/.config/yazi/flavors/vague.yazi/flavor.toml;
  };

  xdg.mimeApps = {
    enable = true;

    defaultApplications = let
      helium = [
        "helium.desktop"
      ];
    in {
      "text/xml" = helium;
      "text/html" = helium;
      "x-scheme-handler/http" = helium;
      "x-scheme-handler/https" = helium;
    };
  };
}
