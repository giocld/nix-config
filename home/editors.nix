{ lib, pkgs, ... }:

let
  rule = scope: fg: {
    inherit scope;
    settings.foreground = fg;
  };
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

      profiles.default = {
        extensions = with pkgs.vscode-extensions; [
          jnoortheen.nix-ide
          rust-lang.rust-analyzer
        ];

        userSettings = {
          "window.customMenuBarAltFocus" = false;
          "window.menuBarVisibility" = "toggle";
          "window.titleBarStyle" = "native";
          "window.title" = " ";
          "window.commandCenter" = false;

          "workbench.colorTheme" = lib.mkForce "Default Dark Modern";
          "workbench.startupEditor" = "none";
          "workbench.activityBar.visible" = false;
          "workbench.statusBar.visible" = false;
          "workbench.layoutControl.enabled" = false;
          "workbench.tree.renderIndentGuides" = "none";
          "workbench.editor.showTabs" = "none";

          "editor.fontFamily" = "OpenMono Nerd";
          "editor.fontSize" = lib.mkForce 12;
          "editor.fontLigatures" = true;
          "editor.minimap.enabled" = false;
          "editor.glyphMargin" = false;
          "editor.folding" = false;
          "editor.showFoldingControls" = "never";
          "editor.guides.indentation" = false;
          "editor.renderLineHighlight" = "none";
          "editor.renderWhitespace" = "none";
          "editor.overviewRulerBorder" = false;
          "editor.hideCursorInOverviewRuler" = true;
          "editor.scrollbar.vertical" = "hidden";
          "editor.scrollbar.horizontal" = "hidden";
          "editor.stickyScroll.enabled" = false;
          "editor.bracketPairColorization.enabled" = false;
          "editor.cursorBlinking" = "phase";
          "editor.cursorSmoothCaretAnimation" = "on";
          "editor.tabSizing" = "shrink";

          "files.autoSave" = "onFocusChange";

          "breadcrumbs.enabled" = false;

          "explorer.openEditors.visible" = 0;
          "explorer.compactFolders" = true;
          "explorer.decorations.colors" = false;

          "terminal.integrated.fontFamily" = "OpenMono Nerd";
          "terminal.integrated.minimumContrastRatio" = 1;

          "workbench.colorCustomizations" = {
            # base
            foreground = "#cacccc";
            descriptionForeground = "#7f7f7f";
            disabledForeground = "#5d6367";
            border = "#212121";
            contrastBorder = "#212121";
            focusBorder = "#798186";
            "selection.background" = "#798186";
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

          "editor.tokenColorCustomizations" = {
            comments = "#5d6367";
            strings = "#c9c2b4";
            numbers = "#d87c4a";
            keywords = "#798186";
            types = "#a5aeb4";
            functions = "#9fa5a9";
            variables = "#cacccc";

            textMateRules = [
              (rule "constant" "#d9dbdc")
              (rule "constant.language" "#a5aeb4")
              (rule "constant.numeric" "#d87c4a")
              (rule "constant.character" "#c9c2b4")
              (rule "constant.character.escape" "#d87c4a")
              (rule "constant.other" "#d9dbdc")

              (rule "entity.name.function" "#9fa5a9")
              (rule "entity.name.function.macro" "#9fa5a9")
              (rule "entity.name.type" "#a5aeb4")
              (rule "entity.name.tag" "#a5aeb4")
              (rule "entity.name.label" "#9fa5a9")
              (rule "entity.other.attribute-name" "#aeaeae")
              (rule "entity.name.namespace" "#aeaeae")

              (rule "keyword.operator" "#798186")
              (rule "storage.type" "#a5aeb4")

              (rule "support.function" "#9fa5a9")
              (rule "support.function.builtin" "#a5aeb4")
              (rule "support.type" "#a5aeb4")
              (rule "support.type.builtin" "#a5aeb4")
              (rule "support.variable.property" "#aeaeae")

              (rule "variable.language" "#a5aeb4")
              (rule "variable.parameter" "#aeaeae")
              (rule "variable.function" "#9fa5a9")
              (rule "variable.other.property" "#aeaeae")
              (rule "variable.other.member" "#aeaeae")

              (rule "punctuation" "#7f7f7f")
              (rule "meta" "#aeaeae")
              (rule "namespace" "#aeaeae")
              (rule "preprocessor" "#a5aeb4")
              (rule "meta.preprocessor" "#a5aeb4")

              (rule "markup.heading" "#9fa5a9")
              (rule "markup.bold" "#9fa5a9")
              (rule "markup.italic" "#c9c2b4")
              (rule "markup.list" "#d87c4a")
              (rule "markup.quote" "#798186")
              (rule "markup.link" "#798186")
              (rule "markup.underline.link" "#798186")
              (rule "markup.raw" "#c9c2b4")

              (rule "string.escape" "#d87c4a")
              (rule "string.regexp" "#c9c2b4")
              (rule "string.other.link" "#798186")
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

    gcc
    cargo
    rustc
    cmake
    pkg-config
    ripgrep
    fd

    python3
    uv
    nodejs_22
    typescript
    eslint

    rustfmt
    clippy

    # clang itself is left out: its wrapper ships bin/ld.gold, which collides
    # with gcc's in the Home Manager buildEnv. Use clang from a devShell instead;
    # clangd/clang-format still come from clang-tools above.
    gdb
    lldb
    ninja

    delta
    git-lfs

    # jq for hyprctl -j, shellcheck for hand-written scripts, stylua for Lua config
    jq
    yq-go
    shellcheck
    shfmt
    stylua

    just
    hyperfine
    wget
    tree
    sqlite
    ncdu
    openssl

    act
    hadolint

    # JDK itself is in apps.nix
    gradle
    maven

    # comma + nix-index for one-off runs, nix-tree for closure sizes,
    # statix/deadnix for linting this repo
    comma
    nix-index
    nix-tree
    statix
    deadnix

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

  # VSCodium rewrites settings.json, which HM links read-only, so make a
  # writable copy after every switch.
  home.activation.makeVscodiumSettingsWritable = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    settings="$HOME/.config/VSCodium/User/settings.json"
    if [ -L "$settings" ]; then
      cp -L "$settings" "$settings.tmp" && mv "$settings.tmp" "$settings" && chmod u+w "$settings"
    fi
    rm -f "$HOME/.config/VSCodium/User/settings.json.backup"
  '';
}
