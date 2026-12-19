{ pkgs, ... }:

let
  script = name: {
    source = ./files/.local/bin/${name};
    executable = true;
  };
in
{
  home.packages = with pkgs; [
    tilt

    lazydocker
    fastfetch

    ffmpeg
    _7zz
    unzip
    gnumake
    fluidsynth
    bun

    eza
    starship
    wlr-randr
    fuzzel
  ];

  programs = {
    # programs.btop (not just the package) so stylix generates its theme
    btop.enable = true;

    tmux = {
      enable = true;
      keyMode = "vi";
      plugins = with pkgs.tmuxPlugins; [
        resurrect
        continuum
        yank
        vim-tmux-navigator
      ];
      # The module's generated config comes first; tmux.conf then overrides
      # its defaults.
      extraConfig = ''
        ${builtins.readFile ./files/.config/tmux/tmux.conf}
        # tmux-continuum: auto-save every 10 min, restore last session on server start
        set -g @continuum-save-interval '10'
        set -g @continuum-restore 'on'

        # tmux-resurrect: persist nvim sessions and background programs
        set -g @resurrect-strategy-nvim 'session'
        set -g @resurrect-processes '~~ btop fish'

        # tmux-yank: vi-style yank into system clipboard (wl-copy is auto-detected)
        set -g @shell_mode 'vi'

        # fzf session picker
        bind S display-popup -E -w 50% -h 60% "~/.local/bin/tmux-session-picker"
      '';
    };

    bat.enable = true;

    carapace = {
      enable = true;
      enableFishIntegration = true;
    };

    direnv = {
      enable = true;
      # Provides `use flake` and caches dev shells.
      nix-direnv.enable = true;
      enableFishIntegration = true;
    };

    fzf.enable = true;

    zoxide = {
      enable = true;
      enableFishIntegration = true;
    };
  };

  xdg.configFile."fish/config.fish".source = ./files/.config/fish/config.fish;
  xdg.configFile."fish/conf.d/solitude_theme.fish".source =
    ./files/.config/fish/conf.d/solitude_theme.fish;
  xdg.configFile."starship/starship.toml".source = ./files/.config/starship/starship.toml;
  xdg.configFile."fastfetch/config.jsonc".source = ./files/.config/fastfetch/config.jsonc;
  xdg.configFile."fastfetch/logo.txt".source = ./files/.config/fastfetch/logo.txt;
  xdg.configFile."fuzzel/fuzzel.ini".source = ./files/.config/fuzzel/fuzzel.ini;

  home.file = {
    ".local/bin/audio-menu" = script "audio-menu";
    ".local/bin/tmux-session-picker" = script "tmux-session-picker";
    ".local/bin/tmux-dev" = script "tmux-dev";
  };
}
