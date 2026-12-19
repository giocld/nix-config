{
  username,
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

  home.packages = with pkgs; [
    helium
    fastpotify
    magnitude
    deltatune
    opencode-desktop
    crypt
    obsidian
    zathura
  ];

  programs = {
    git = {
      enable = true;
      settings.user.email = "georgspiliopouloss@gmail.com";
      settings.user.name = "giocld";

      # delta as pager; --color-only stops the interactive filter from
      # re-processing ANSI codes.
      settings.core.pager = "delta";
      settings.interactive.diffFilter = "delta --color-only";

      settings.delta = {
        navigate = true;
        line-numbers = true;
        side-by-side = true;
      };

      settings.merge.conflictStyle = "zdiff3";
    };

    git-credential-oauth.enable = true;

    lazygit.enable = true;
    gh.enable = true;
  };

  systemd.user.startServices = false;

  services.gnome-keyring.enable = true;
}
