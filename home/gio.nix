{
  username,
  terminal,
  helium,
  fastpotify,
  magnitude,
  deltatune,
  opencode-rune,
  crypt,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    inputs.nixcord.homeModules.default

    ./shell.nix
    ./wm.nix
    ./kde.nix
    ./editors.nix
    ./apps.nix
    ./pi.nix
    ./deltatune.nix
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "24.11";

  home.packages = [
    helium
    fastpotify
    magnitude
    deltatune
    opencode-rune
    crypt
    pkgs.obsidian
    pkgs.zathura
  ];

  programs = {
    git = {
      enable = true;
      settings.user.email = "georgspiliopouloss@gmail.com";
      settings.user.name = "giocld";

      # delta as the pager for diff/log/show. --color-only keeps the
      # interactive add/reset filter from re-processing ANSI codes.
      settings.core.pager = "delta";
      settings.interactive.diffFilter = "delta --color-only";

      settings.delta = {
        navigate = true;
        line-numbers = true;
        side-by-side = true;
      };

      # Easier-to-read conflict hunks.
      settings.merge.conflictStyle = "zdiff3";
    };

    git-credential-oauth.enable = true;

    lazygit.enable = true;
    gh.enable = true;
  };

  systemd.user.startServices = false;

  services.gnome-keyring.enable = true;

  home.persistence."/pers/home/${username}" = {
    allowOther = true;

    directories = [
      # "document"
      "download"
      "project"

      ".config/xfce4/xfconf"
      ".config/Proton"
      ".config/vesktop"

      # magnitude: CLI releases, inference backends, downloaded models
      ".magnitude"
    ];

    files = [
      ".local/share/zoxide/db.zo"
    ];
  };
}
