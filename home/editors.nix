{ lib, pkgs, pi, ... }:

let
  flattenAttrs = path: set: builtins.foldl' (acc: name:
    let
      value = set.${name};
      newPath = path ++ [ name ];
    in
      if builtins.isAttrs value
      then acc // flattenAttrs newPath value
      else acc // { "${builtins.concatStringsSep "." newPath}" = value; }
  ) {} (builtins.attrNames set);
in
{
  programs = {
    neovim = {
      enable = true;
      viAlias = false;
      vimAlias = true;
      withPython3 = false;
      withRuby = false;
    };

    vscodium = {
      enable = true;
      package = pkgs.vscodium;

      profiles.default = {
        extensions = with pkgs.vscode-extensions; [
          jnoortheen.nix-ide
          rust-lang.rust-analyzer
        ];

        userSettings = flattenAttrs [] {
          # ---- minimal ui ----
          window = {
            customMenuBarAltFocus = false;
            menuBarVisibility = "toggle";
            titleBarStyle = "native";
            title = " ";
            commandCenter = false;
          };

          workbench = {
            colorTheme = lib.mkForce "Default Dark Modern";
            startupEditor = "none";
            activityBar.visible = false;
            statusBar.visible = false;
            layoutControl.enabled = false;
            tree.renderIndentGuides = "none";
            editor.showTabs = "none";
          };

          editor = {
            fontFamily = "OpenMono Nerd";
            fontSize = lib.mkForce 12;
            fontLigatures = true;

            minimap.enabled = false;
            glyphMargin = false;
            folding = false;
            showFoldingControls = "never";
            guides.indentation = false;
            renderLineHighlight = "none";
            renderWhitespace = "none";
            overviewRulerBorder = false;
            hideCursorInOverviewRuler = true;
            scrollbar.vertical = "hidden";
            scrollbar.horizontal = "hidden";
            stickyScroll.enabled = false;
            bracketPairColorization.enabled = false;
            cursorBlinking = "phase";
            cursorSmoothCaretAnimation = "on";
            tabSizing = "shrink";
          };

          files.autoSave = "onFocusChange";

          breadcrumbs.enabled = false;

          explorer = {
            openEditors.visible = 0;
            compactFolders = true;
            decorations.colors = false;
          };

          terminal.integrated = {
            fontFamily = "OpenMono Nerd";
            minimumContrastRatio = 1;
          };

          # ---- vague workbench colors ----
          workbench.colorCustomizations = {
            # base
            foreground = "#cacccc";
            descriptionForeground = "#7f7f7f";
            disabledForeground = "#5d6367";
            border = "#212121";
            contrastBorder = "#212121";
            focusBorder = "#798186";
            selection.background = "#798186";
            errorForeground = "#de6145";

            # editor
            "editor.background" = "#101315";
            "editor.foreground" = "#cacccc";
            "editorLineNumber.foreground" = "#7f7f7f";
            "editorLineNumber.activeForeground" = "#cacccc";
            "editorCursor.foreground" = "#798186";
            "editor.selectionBackground" = "#798186";
            "editor.inactiveSelectionBackground" = "#2c2c2d";
            "editor.lineHighlightBackground" = "#1e1e1e";
            "editorIndentGuide.background" = "#212121";
            "editorIndentGuide.activeBackground" = "#2c2c2d";
            "editorGutter.background" = "#101315";
            "editor.findMatchBackground" = "#4b4e55";
            "editor.findMatchBorder" = "#798186";
            "editorError.foreground" = "#de6145";
            "editorWarning.foreground" = "#d87c4a";
            "editorInfo.foreground" = "#798186";
            "editorLink.foreground" = "#798186";
            "editorBracketMatch.border" = "#798186";

            # widgets / popups
            "editorWidget.background" = "#1e1e1e";
            "editorWidget.border" = "#212121";
            "editorSuggestWidget.background" = "#1e1e1e";
            "editorSuggestWidget.selectedBackground" = "#212121";
            "editorHoverWidget.background" = "#1e1e1e";
            "editorHoverWidget.border" = "#212121";

            # input / dropdown / button
            "input.background" = "#1e1e1e";
            "input.foreground" = "#cacccc";
            "input.border" = "#212121";
            "input.placeholderForeground" = "#5d6367";
            "inputOption.activeBorder" = "#798186";
            "dropdown.background" = "#1e1e1e";
            "dropdown.foreground" = "#cacccc";
            "dropdown.border" = "#212121";
            "button.background" = "#212121";
            "button.hoverBackground" = "#2c2c2d";
            "button.foreground" = "#cacccc";
            "badge.background" = "#798186";
            "badge.foreground" = "#101315";

            # lists / sidebar
            "list.background" = "#101315";
            "list.foreground" = "#cacccc";
            "list.hoverBackground" = "#212121";
            "list.focusBackground" = "#212121";
            "list.activeSelectionBackground" = "#2c2c2d";
            "list.activeSelectionForeground" = "#cacccc";
            "list.inactiveSelectionBackground" = "#212121";
            "list.highlightForeground" = "#798186";
            "sideBar.background" = "#101315";
            "sideBar.foreground" = "#cacccc";
            "sideBar.border" = "#212121";
            "sideBarTitle.foreground" = "#7f7f7f";
            "sideBarSectionHeader.background" = "#1e1e1e";

            # activity / status / title bars
            "activityBar.background" = "#101315";
            "activityBar.foreground" = "#7f7f7f";
            "activityBar.inactiveForeground" = "#5d6367";
            "activityBar.activeBorder" = "#798186";
            "activityBarBadge.background" = "#798186";
            "activityBarBadge.foreground" = "#101315";
            "statusBar.background" = "#101315";
            "statusBar.foreground" = "#7f7f7f";
            "statusBar.border" = "#212121";
            "statusBarItem.hoverBackground" = "#212121";
            "titleBar.activeBackground" = "#101315";
            "titleBar.activeForeground" = "#cacccc";
            "titleBar.inactiveBackground" = "#1e1e1e";
            "titleBar.border" = "#212121";

            # tabs / editor group / panel
            "editorGroupHeader.tabsBackground" = "#101315";
            "editorGroupHeader.border" = "#212121";
            "editorGroup.border" = "#212121";
            "tab.activeBackground" = "#1e1e1e";
            "tab.activeForeground" = "#cacccc";
            "tab.activeBorder" = "#798186";
            "tab.inactiveBackground" = "#101315";
            "tab.inactiveForeground" = "#7f7f7f";
            "tab.hoverBackground" = "#212121";
            "tab.border" = "#212121";
            "panel.background" = "#101315";
            "panel.border" = "#212121";
            "panelTitle.activeBorder" = "#798186";
            "panelTitle.activeForeground" = "#cacccc";
            "panelTitle.inactiveForeground" = "#7f7f7f";

            # quick input / menu / notification
            "quickInput.background" = "#1e1e1e";
            "quickInput.foreground" = "#cacccc";
            "menu.background" = "#1e1e1e";
            "menu.foreground" = "#cacccc";
            "menu.selectionBackground" = "#2c2c2d";
            "menu.selectionForeground" = "#cacccc";
            "menu.border" = "#212121";
            "notification.background" = "#1e1e1e";
            "notification.border" = "#212121";

            # scrollbar
            "scrollbarSlider.background" = "#212121";
            "scrollbarSlider.hoverBackground" = "#2c2c2d";
            "scrollbarSlider.activeBackground" = "#2c2c2d";

            # terminal
            "terminal.background" = "#101315";
            "terminal.foreground" = "#cacccc";
            # solitude ANSI palette (kitty colors.toml)
            "terminal.ansiBlack" = "#101315";
            "terminal.ansiRed" = "#565d60";
            "terminal.ansiGreen" = "#9fa5a9";
            "terminal.ansiYellow" = "#d9dbdc";
            "terminal.ansiBlue" = "#798186";
            "terminal.ansiMagenta" = "#aeaeae";
            "terminal.ansiCyan" = "#707070";
            "terminal.ansiWhite" = "#cbc2be";
            "terminal.ansiBrightBlack" = "#4b4e55";
            "terminal.ansiBrightRed" = "#de6145";
            "terminal.ansiBrightGreen" = "#9fa5a9";
            "terminal.ansiBrightYellow" = "#c9c2b4";
            "terminal.ansiBrightBlue" = "#5d6367";
            "terminal.ansiBrightMagenta" = "#9a9a9a";
            "terminal.ansiBrightCyan" = "#707070";
            "terminal.ansiBrightWhite" = "#a5aeb4";

            # git
            "gitDecoration.addedResourceForeground" = "#9fa5a9";
            "gitDecoration.modifiedResourceForeground" = "#c9c2b4";
            "gitDecoration.deletedResourceForeground" = "#de6145";
            "gitDecoration.untrackedResourceForeground" = "#798186";
          };

          # ---- vague syntax colors ----
          editor.tokenColorCustomizations = {
            comments = "#5d6367";
            strings = "#c9c2b4";
            numbers = "#d87c4a";
            keywords = "#798186";
            types = "#a5aeb4";
            functions = "#9fa5a9";
            variables = "#cacccc";

            textMateRules = [
              { scope = "constant"; settings.foreground = "#d9dbdc"; }
              { scope = "constant.language"; settings.foreground = "#a5aeb4"; }
              { scope = "constant.numeric"; settings.foreground = "#d87c4a"; }
              { scope = "constant.character"; settings.foreground = "#c9c2b4"; }
              { scope = "constant.character.escape"; settings.foreground = "#d87c4a"; }
              { scope = "constant.other"; settings.foreground = "#d9dbdc"; }

              { scope = "entity.name.function"; settings.foreground = "#9fa5a9"; }
              { scope = "entity.name.function.macro"; settings.foreground = "#9fa5a9"; }
              { scope = "entity.name.type"; settings.foreground = "#a5aeb4"; }
              { scope = "entity.name.tag"; settings.foreground = "#a5aeb4"; }
              { scope = "entity.name.label"; settings.foreground = "#9fa5a9"; }
              { scope = "entity.other.attribute-name"; settings.foreground = "#aeaeae"; }
              { scope = "entity.name.namespace"; settings.foreground = "#aeaeae"; }

              { scope = "keyword.operator"; settings.foreground = "#798186"; }
              { scope = "storage.type"; settings.foreground = "#a5aeb4"; }

              { scope = "support.function"; settings.foreground = "#9fa5a9"; }
              { scope = "support.function.builtin"; settings.foreground = "#a5aeb4"; }
              { scope = "support.type"; settings.foreground = "#a5aeb4"; }
              { scope = "support.type.builtin"; settings.foreground = "#a5aeb4"; }
              { scope = "support.variable.property"; settings.foreground = "#aeaeae"; }

              { scope = "variable.language"; settings.foreground = "#a5aeb4"; }
              { scope = "variable.parameter"; settings.foreground = "#aeaeae"; }
              { scope = "variable.function"; settings.foreground = "#9fa5a9"; }
              { scope = "variable.other.property"; settings.foreground = "#aeaeae"; }
              { scope = "variable.other.member"; settings.foreground = "#aeaeae"; }

              { scope = "punctuation"; settings.foreground = "#7f7f7f"; }
              { scope = "meta"; settings.foreground = "#aeaeae"; }
              { scope = "namespace"; settings.foreground = "#aeaeae"; }
              { scope = "preprocessor"; settings.foreground = "#a5aeb4"; }
              { scope = "meta.preprocessor"; settings.foreground = "#a5aeb4"; }

              { scope = "markup.heading"; settings.foreground = "#9fa5a9"; }
              { scope = "markup.bold"; settings.foreground = "#9fa5a9"; }
              { scope = "markup.italic"; settings.foreground = "#c9c2b4"; }
              { scope = "markup.list"; settings.foreground = "#d87c4a"; }
              { scope = "markup.quote"; settings.foreground = "#798186"; }
              { scope = "markup.link"; settings.foreground = "#798186"; }
              { scope = "markup.underline.link"; settings.foreground = "#798186"; }
              { scope = "markup.raw"; settings.foreground = "#c9c2b4"; }

              { scope = "string.escape"; settings.foreground = "#d87c4a"; }
              { scope = "string.regexp"; settings.foreground = "#c9c2b4"; }
              { scope = "string.other.link"; settings.foreground = "#798186"; }
            ];
          };
        };
      };
    };
  };

  home.packages = with pkgs; [
    zed-editor
    opencode
    claude-code
    intellij-idea
    pi

    pyright
    ruff
    lua-language-server
    clang-tools
    vim-language-server
    bash-language-server
    yaml-language-server
    rust-analyzer
    gopls
    go
    nixd
    nixfmt
    texlab

    git
    gcc
    cargo
    rustc
    cmake
    pkg-config
    ripgrep
    fd

    # Runtimes / language tooling not covered by the LSPs above
    python3
    uv
    nodejs_22
    typescript
    eslint

    # Rust toolchain extras (cargo fmt / cargo clippy)
    rustfmt
    clippy

    # C/C++ debuggers and build backend. The clang *compiler* is deliberately
    # not installed here: its wrapper ships bin/ld.gold, which collides with
    # gcc's in the Home Manager buildEnv. Use `clang` from a project devShell
    # (e.g. `pkgs.mkShell { packages = [ pkgs.clang ]; }`) when needed;
    # clangd/clang-format still come from clang-tools above.
    gdb
    lldb
    ninja

    # Git quality of life
    delta
    git-lfs

    # Shell / config scripting: jq for hyprctl -j, shellcheck for the
    # hand-written scripts, stylua now that the Hyprland config is Lua
    jq
    yq-go
    shellcheck
    shfmt
    stylua

    # General dev utilities
    just
    hyperfine
    wget
    tree
    sqlite
    ncdu
    openssl

    # CI / container tooling
    act
    hadolint

    # JVM build tools (the JDK itself is in apps.nix)
    gradle
    maven

    # Nix workflow: comma + nix-index for one-off runs, nix-tree for
    # closure sizes, statix/deadnix for linting this repo
    comma
    nix-index
    nix-tree
    statix
    deadnix

    # Go extras (go/gopls are above)
    gotools
    golangci-lint
  ];

  home.file = {
    ".config/nvim".source = ./files/.config/nvim;
    ".config/zed/settings.json".source = ./files/.config/zed/settings.json;
    ".config/zed/keymap.json".source = ./files/.config/zed/keymap.json;
    ".config/zed/themes/vague.json".source = ./files/.config/zed/themes/vague.json;
    ".local/bin/nvim-python3" = {
      executable = true;
      source = "${pkgs.python3.withPackages (ps: [ ps.pynvim ])}/bin/python3";
    };
  };

  # VSCodium writes to its settings.json when you change settings in the UI;
  # home-manager links it into the read-only store, so replace it with a
  # writable copy after every switch.
  home.activation.makeVscodiumSettingsWritable = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    settings="$HOME/.config/VSCodium/User/settings.json"
    if [ -L "$settings" ]; then
      cp -L "$settings" "$settings.tmp" && mv "$settings.tmp" "$settings" && chmod u+w "$settings"
    fi
    rm -f "$HOME/.config/VSCodium/User/settings.json.backup"
  '';

  # Zed auto-downloads some language servers (e.g. package-version-server) as
  # generic dynamically-linked binaries, which NixOS cannot execute. Patch them
  # to use the Nix dynamic loader whenever zed pulls a fresh copy.
  home.activation.patchZedLanguageServers = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    for server in $HOME/.local/share/zed/languages/*/*; do
      [ -f "$server" ] || continue
      if [ "$(${pkgs.patchelf}/bin/patchelf --print-interpreter "$server" 2>/dev/null)" = "/lib64/ld-linux-x86-64.so.2" ]; then
        ${pkgs.patchelf}/bin/patchelf \
          --set-interpreter ${pkgs.glibc}/lib/ld-linux-x86-64.so.2 \
          --add-rpath ${lib.makeLibraryPath [ pkgs.openssl pkgs.gcc.cc.lib pkgs.glibc ]} \
          "$server"
      fi
    done
  '';
}
