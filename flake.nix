{
  description = "my personal nix config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    nixpkgs-unstable.follows = "nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence.url = "github:nix-community/impermanence";

    stylix = {
      url = "github:danth/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    anyrun = {
      url = "github:anyrun-org/anyrun";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord = {
      url = "github:kaylorben/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hy3.url = "github:outfoxxed/hy3?ref=hl0.47.0";

    # fastpotify: v0.7.0+ bundles libprojectM (MilkDrop) and has git deps in
    # Cargo.lock, so we build via upstream's own flake package (it pins its Rust
    # toolchain) instead of a local derivation. To upgrade: change the tag here,
    # run `nix flake lock --update-input fastpotify`, then `nixos-rebuild switch`.
    fastpotify.url = "github:crmne/fastpotify/v0.18.0";

    # Declarative Plasma 6 settings (panels, kwinrc, fonts, widgets).
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # KWin blur fork behind the Liquid Glass theme. Pinned to the release that
    # supports Plasma 6.8, which is what nixpkgs currently ships.
    kwin-effects-glass = {
      url = "github:4v3ngR/kwin-effects-glass/20261016-6.8.0-support";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The matching application style + window decoration (the actual liquid
    # glass theme, not a custom panel tint).
    glass-theme = {
      url = "github:4v3ngR/Glass/7f3ec7c5f2759cece144e6513047bfd5cafe4080";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Dependency layer cached separately, so patching Crypt (pkgs/crypt.nix)
    # recompiles only its own crates.
    crane.url = "github:ipetkov/crane";
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      impermanence,
      stylix,
      anyrun,
      nixcord,
      hy3,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      username = "gio";
      terminal = "kitty";

      pkgs = import nixpkgs { inherit system; };

      extraSpecialArgs = {
        inherit username terminal;

        assets = import ./assets;

        inputs = {
          inherit
            anyrun
            hy3
            impermanence
            nixcord
            stylix
            ;

          kwin-effects-glass = inputs.kwin-effects-glass;
          plasma-manager = inputs.plasma-manager;
        };

        helium = pkgs.callPackage ./pkgs/helium.nix { };

        serenity-emoji = pkgs.callPackage ./pkgs/serenity-emoji { };

        openmono = pkgs.callPackage ./pkgs/openmono.nix { };

        pi = pkgs.callPackage ./pkgs/pi.nix { };

        # Needs Rust >= 1.95 (edition 2024); upstream's flake pins its own toolchain.
        fastpotify = inputs.fastpotify.packages.${system}.default;

        magnitude = pkgs.callPackage ./pkgs/magnitude.nix { };

        deltatune = pkgs.callPackage ./pkgs/deltatune.nix { };

        opencode-rune = pkgs.callPackage ./pkgs/opencode-rune.nix { };

        crypt = pkgs.callPackage ./pkgs/crypt.nix { craneLib = inputs.crane.mkLib pkgs; };

        liquidglass-widgets = pkgs.callPackage ./pkgs/liquidglass-widgets.nix { };

        sumac-icons = pkgs.callPackage ./pkgs/sumac-icons.nix { };

        panel-opacity = pkgs.callPackage ./pkgs/panel-opacity.nix { };
      };

      overlays = [
        # The pinned kwin-effects-glass tag predates upstream's `overlays`
        # output, so build its two packages against our own KWin (6.8) here.
        (final: _prev: {
          kwin-glass = final.kdePackages.callPackage "${inputs.kwin-effects-glass}/nix/package.nix" { };
          kwin-glass-x11 =
            final.kdePackages.callPackage "${inputs.kwin-effects-glass}/nix/package-x11.nix"
              { };

          glass-qt6 = final.kdePackages.callPackage "${inputs.glass-theme}/nix/package.nix" { };
        })

        (final: _: {
          inputs = builtins.mapAttrs (
            _: flake:
            let
              legacyPackages = (flake.legacyPackages or { }).${final.stdenv.hostPlatform.system} or { };
              packages = (flake.packages or { }).${final.stdenv.hostPlatform.system} or { };
            in
            if legacyPackages != { } then legacyPackages else packages
          ) inputs;
        })

        (final: prev: {
          hy3 = final.callPackage "${inputs.hy3}/default.nix" {
            hyprland = final.hyprland;
            hlversion = final.hyprland.version;
            keepDebugInfo = final.stdenvAdapters.keepDebugInfo;
          };

          Hyprspace = final.callPackage ./pkgs/hyprspace.nix {
            hyprland = final.hyprland;
          };

          # wf-touch pinned to the revision hyprgrass 0.8.2+0.56.2 expects;
          # shadows nixpkgs' newer one (gesture-action API changed upstream).
          wf-touch = final.callPackage ./pkgs/wf-touch.nix { };

          hyprgrass = final.callPackage ./pkgs/hyprgrass.nix {
            hyprland = final.hyprland;
            wf-touch = final.wf-touch;
          };

          # nixpkgs' anyrun depends on aws-lc-sys but doesn't list aws-lc in
          # buildInputs. Since nixpkgs' cargo-setup-hook now sets
          # AWS_LC_SYS_USE_SYSTEM=1 for every Rust build, the crate's build
          # script panics instead of building AWS-LC from source. Providing the
          # (binding-equipped) nixpkgs aws-lc makes system detection succeed.
          anyrun = prev.anyrun.overrideAttrs (old: {
            buildInputs = (old.buildInputs or [ ]) ++ [ final.aws-lc ];
          });

          # Upstream master adapted its hyprctl calls to Hyprland 0.56's Lua
          # config (hyprctl eval "hl.monitor(...)"); nixpkgs' Feb 2026
          # snapshot still emits `hyprctl keyword`, which 0.56 rejects.
          iio-hyprland = prev.iio-hyprland.overrideAttrs (old: {
            version = "0-unstable-2026-09-07";

            src = final.fetchFromGitHub {
              owner = "JeanSchoeller";
              repo = "iio-hyprland";
              rev = "8f562190a057c0b2b18dc703041da1a4a447a2a6";
              hash = "sha256-RrknSGqeQH5vGnOnhoj13/tQ1AD07oz+xGMcvAnPkvc=";
            };
          });

          # nixpkgs' localsend 1.18.0 links the Flutter binary against
          # libz.so.1 but doesn't list zlib in runtimeDependencies, so the
          # wrapper's LD_LIBRARY_PATH (and the binary's RUNPATH) omit it and
          # startup dies with "libz.so.1: cannot open shared object file".
          localsend = prev.localsend.overrideAttrs (old: {
            runtimeDependencies = (old.runtimeDependencies or [ ]) ++ [ final.zlib ];
          });

          swaylock = prev.swaylock.overrideAttrs (old: {
            version = "1.8.6";

            src = final.fetchFromGitHub {
              owner = "swaywm";
              repo = "swaylock";
              rev = "v1.8.6";
              hash = "sha256-AkH3i9egklFm8z+0M46jFx9VubGWsRGwN1eLkrwkgfs=";
            };
          });

          # Pinned nixpkgs ships 2.1.1867; override with the upstream release
          # jar. To upgrade: change version + URL here, prefetch the new hash
          # (`nix store prefetch-file --hash-type sha256 <jar-url>`), rebuild.
          suwayomi-server = prev.suwayomi-server.overrideAttrs (old: {
            version = "2.4.2373";

            src = final.fetchurl {
              url = "https://github.com/Suwayomi/Suwayomi-Server/releases/download/v2.4.2373/Suwayomi-Server-v2.4.2373.jar";
              hash = "sha256-3QXVI8x4W3rPkMn+rAvITFPV+zr1qyozZTZG4gduUhc=";
            };
          });

          neovim-unwrapped = nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.neovim-unwrapped;

          # Unstable: pinned stable ships Rust < 1.95, zed needs >= 1.98.
          cargo = nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.cargo;

          rustc = nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.rustc;

          zed-editor = nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.zed-editor;

          opencode = nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.opencode;

          fastfetch = nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.fastfetch;

          # yazi from unstable: the pinned stable nixpkgs (Jan 2025) ships an
          # old yazi whose theme schema ([manager], etc.) predates the current
          # flavor system ([mgr]/[tabs]/...).
          yazi = nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.yazi;
        })
      ];
    in
    {
      # Exposed so `nix-update --flake opencode-rune` can locate the package
      # and rewrite pkgs/opencode-rune.nix when a new dev build ships.
      packages.${system} = {
        opencode-rune = extraSpecialArgs.opencode-rune;
        liquidglass-widgets = extraSpecialArgs.liquidglass-widgets;
      };

      # One-command update: asks GitHub for the newest release, rewrites
      # version + hash in pkgs/opencode-rune.nix, then builds it to check.
      # Run from the repo root: `nix run .#update-opencode-rune`.
      apps.${system}.update-opencode-rune = {
        type = "app";
        program = toString (
          pkgs.writeShellScript "update-opencode-rune" ''
            if [ ! -e flake.nix ]; then
              echo "error: run this from the nix-config repo root" >&2
              exit 1
            fi
            exec ${pkgs.nix-update}/bin/nix-update opencode-rune \
              --flake --version=unstable --use-github-releases --build "$@"
          ''
        );
      };

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;

        specialArgs = extraSpecialArgs;

        modules = [
          ./hosts/nixos/configuration.nix
          ./hosts/nixos/kde.nix
          home-manager.nixosModules.home-manager
          impermanence.nixosModules.impermanence
          stylix.nixosModules.stylix
          {
            nixpkgs.overlays = overlays;

            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              backupCommand = "${pkgs.coreutils}/bin/mv --force";

              extraSpecialArgs = extraSpecialArgs;

              users.gio = import ./home/gio.nix;
            };
          }
        ];
      };
    };
}
