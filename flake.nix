{
  description = "my personal nix config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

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

    # v0.7.0+ has git deps in Cargo.lock, so use upstream's flake package.
    # To upgrade: bump the tag, run `nix flake update fastpotify`.
    fastpotify.url = "github:crmne/fastpotify/v0.18.0";

    t3code-flake = {
      url = "github:omarcresp/t3code-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative Plasma 6 settings.
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # KWin blur fork; tag must match the Plasma version nixpkgs ships (6.8).
    kwin-effects-glass = {
      url = "github:4v3ngR/kwin-effects-glass/20261016-6.8.0-support";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Matching application style and window decoration.
    glass-theme = {
      url = "github:4v3ngR/Glass/7f3ec7c5f2759cece144e6513047bfd5cafe4080";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Source-only inputs for custom packages; Dependabot bumps flake.lock.
    deltatune-src = {
      url = "github:giocld/deltatune";
      flake = false;
    };
    # main moved to the Hyprland 0.58 namespace layout; pin the last
    # commit compatible with the Hyprland 0.57 API.
    hyprgrass-src = {
      url = "github:horriblename/hyprgrass/e405630d86be3bc9889f79a61f00411bb1070f6e";
      flake = false;
    };
    hyprspace-src = {
      url = "github:KZDKM/Hyprspace";
      flake = false;
    };
    iio-hyprland-src = {
      url = "github:JeanSchoeller/iio-hyprland";
      flake = false;
    };
    liquidglass-widgets-src = {
      url = "github:jaxparrow07/liquidglass-kde-widgets";
      flake = false;
    };
    pywalfox-native-src = {
      url = "github:Frewacom/pywalfox-native";
      flake = false;
    };
    sumac-icons-src = {
      url = "github:doncsugar/sumac-theme";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      stylix,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      username = "gio";

      permanent = import ./pkgs inputs;
      workarounds = import ./pkgs/apply-workarounds.nix {
        inherit (nixpkgs) lib;
        inherit inputs;
      };
      overlay = nixpkgs.lib.composeExtensions permanent workarounds.overlay;
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ overlay ];
      };

      specialArgs = {
        inherit inputs username;
        terminal = "kitty";
        assets = import ./assets;
      };
    in
    {
      overlays.default = overlay;

      workaroundMeta = workarounds.meta;
      workaroundProbes.${system} = builtins.mapAttrs (
        name: meta:
        nixpkgs.lib.getAttrFromPath (meta.attrPath or [ name ]) (
          import nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [
              permanent
              (workarounds.overlayWithout name)
            ];
          }
        )
      ) workarounds.meta;

      packages.${system} = {
        inherit (pkgs)
          crypt
          deltatune
          helium
          liquidglass-widgets
          magnitude
          opencode-desktop
          panel-opacity
          pi
          serenity-emoji
          sumac-icons
          ;
      };

      # Bumps pkgs/opencode-desktop.nix to the latest dev-channel .deb, then
      # builds it. Run from the repo root: `nix run .#update-opencode-desktop`.
      apps.${system}.update-opencode-desktop = {
        type = "app";
        program = toString (
          pkgs.writeShellScript "update-opencode-desktop" ''
            set -euo pipefail
            if [ ! -e flake.nix ]; then
              echo "error: run this from the nix-config repo root" >&2
              exit 1
            fi
            version=$(${pkgs.curl}/bin/curl -fsSL https://opencode.ai/update/api/dev/desktop/opencode/ | ${pkgs.jq}/bin/jq -r .version)
            url="https://opencode.ai/files/bin/$version/opencode-desktop-linux-amd64.deb"
            hash=$(${pkgs.nix}/bin/nix store prefetch-file --json --hash-type sha256 "$url" | ${pkgs.jq}/bin/jq -r .hash)
            ${pkgs.gnused}/bin/sed -i \
              -e "s|version = \"[^\"]*\";|version = \"$version\";|" \
              -e "s|hash = \"sha256-[^\"]*\";|hash = \"$hash\";|" \
              pkgs/opencode-desktop.nix
            exec ${pkgs.nix}/bin/nix build .#opencode-desktop --no-link "$@"
          ''
        );
      };

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;

        modules = [
          ./hosts/nixos/configuration.nix
          ./hosts/nixos/kde.nix
          home-manager.nixosModules.home-manager
          stylix.nixosModules.stylix
          {
            nixpkgs.overlays = [ overlay ];

            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              backupCommand = "${pkgs.coreutils}/bin/mv --force";
              extraSpecialArgs = specialArgs;
              users.${username} = import ./home/gio.nix;
            };
          }
        ];
      };
    };
}
