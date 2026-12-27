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
    inputs.t3code-flake.packages.${pkgs.stdenv.hostPlatform.system}.t3-code
  ];

  programs = {
    git = {
      enable = true;
      settings = {
        user = {
          email = "georgspiliopouloss@gmail.com";
          name = "giocld";
        };
        merge.conflictStyle = "zdiff3";
      };
    };

    delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        navigate = true;
        line-numbers = true;
        side-by-side = true;
      };
    };

    git-credential-oauth.enable = true;

    lazygit.enable = true;
    gh.enable = true;
  };

  systemd.user.startServices = true;

  services.gnome-keyring.enable = true;
}
