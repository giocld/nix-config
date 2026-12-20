# Local packages and nixpkgs fixes, applied as one overlay.
inputs: final: prev: {
  crypt = final.callPackage ./crypt.nix {
    craneLib = inputs.crane.mkLib final;
    src = inputs.crypt-src;
  };
  deltatune = final.callPackage ./deltatune.nix { src = inputs.deltatune-src; };
  helium = final.callPackage ./helium.nix { };
  liquidglass-widgets = final.callPackage ./liquidglass-widgets.nix {
    src = inputs.liquidglass-widgets-src;
  };
  magnitude = final.callPackage ./magnitude.nix { };
  opencode-desktop = final.callPackage ./opencode-desktop.nix { };
  panel-opacity = final.callPackage ./panel-opacity.nix { };
  pi = final.callPackage ./pi.nix { };
  pywalfox-extension = final.callPackage ./pywalfox-extension.nix { };
  pywalfox-native = final.callPackage ./pywalfox-native.nix {
    src = inputs.pywalfox-native-src;
  };
  serenity-emoji = final.callPackage ./serenity-emoji { };
  sumac-icons = final.callPackage ./sumac-icons.nix { src = inputs.sumac-icons-src; };

  # Needs Rust >= 1.95 (edition 2024); upstream's flake pins its own toolchain.
  fastpotify = inputs.fastpotify.packages.${final.stdenv.hostPlatform.system}.default;

  Hyprspace = final.callPackage ./hyprspace.nix { src = inputs.hyprspace-src; };
  hyprgrass = final.callPackage ./hyprgrass.nix { src = inputs.hyprgrass-src; };

  # Pinned to the revision hyprgrass expects; upstream changed the
  # gesture-action API, so nixpkgs' newer one breaks it.
  wf-touch = final.callPackage ./wf-touch.nix { };

  # Pinned tag predates upstream's `overlays` output, so build its packages
  # here against our own KWin.
  kwin-glass = final.kdePackages.callPackage "${inputs.kwin-effects-glass}/nix/package.nix" { };
  glass-qt6 = final.kdePackages.callPackage "${inputs.glass-theme}/nix/package.nix" { };

  # anyrun needs aws-lc-sys but omits aws-lc from buildInputs, and
  # cargo-setup-hook sets AWS_LC_SYS_USE_SYSTEM=1, so the build panics.
  anyrun = prev.anyrun.overrideAttrs (old: {
    buildInputs = (old.buildInputs or [ ]) ++ [ final.aws-lc ];
  });

  # nixpkgs' snapshot emits `hyprctl keyword`, which Hyprland 0.56 rejects;
  # upstream master already uses the new Lua calls.
  iio-hyprland = prev.iio-hyprland.overrideAttrs {
    version = "0-unstable-2026-11-24";
    src = inputs.iio-hyprland-src;
  };

  # blueman hardcodes a battery emoji in the tray tooltip.
  blueman = prev.blueman.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace blueman/plugins/applet/ShowConnected.py \
        --replace-fail ' 🔋{Battery' ' {Battery'
    '';
  });

  # localsend dlopens libz.so.1 without listing zlib in runtimeDependencies.
  localsend = prev.localsend.overrideAttrs (old: {
    runtimeDependencies = (old.runtimeDependencies or [ ]) ++ [ final.zlib ];
  });

  # Upstream's jar. To upgrade: bump version, `nix store prefetch-file` the URL.
  suwayomi-server = prev.suwayomi-server.overrideAttrs {
    version = "2.4.2373";
    src = final.fetchurl {
      url = "https://github.com/Suwayomi/Suwayomi-Server/releases/download/v2.4.2373/Suwayomi-Server-v2.4.2373.jar";
      hash = "sha256-3QXVI8x4W3rPkMn+rAvITFPV+zr1qyozZTZG4gduUhc=";
    };
  };
}
