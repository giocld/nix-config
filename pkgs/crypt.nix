# Crypt (anomalyco/crypt): local-first mail client built from source as the
# release build, with the same profile and keyring entries as the dev build.
#
# Built with crane in two layers: `deps` holds every crates.io/git dependency
# and only rebuilds when Cargo.lock or the toolchain changes, so patches and
# packaging changes just recompile Crypt's own crates.
#
# Update: bump `rev`, set `hash` to lib.fakeHash, build, paste the hash.
{
  lib,
  craneLib,
  fetchFromGitHub,
  pkg-config,
  python3,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  fontconfig,
  freetype,
  vulkan-loader,
  libGL,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  dbus,
  sqlite,
}:

let
  rev = "53897ebafe0a7e37fff9a5a34935b21b70464193";
  # Loaded with dlopen by winit/wgpu at runtime.
  runtimeLibs = [
    vulkan-loader
    libGL
    wayland
    libxkbcommon
    fontconfig
    freetype
    libx11
    libxcursor
    libxi
    libxrandr
    dbus
  ];

  src = fetchFromGitHub {
    owner = "anomalyco";
    repo = "crypt";
    inherit rev;
    hash = "sha256-OL93Rcjsqe2R+OL4jU+G0RwsSslpja5bTCfqGqs1lXc=";
  };

  common = {
    pname = "crypt";
    version = "0.1.0-unstable-2026-12-15";
    inherit src;

    # The rune git dependency ships vendored crates with Cargo.toml.orig
    # files, which `cargo package` refuses during vendoring.
    cargoVendorDir = craneLib.vendorCargoDeps {
      inherit src;
      overrideVendorGitCheckout = _: drv: drv.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          find . -name Cargo.toml.orig -delete
        '';
      });
    };

    strictDeps = true;
    # The release build: the desktop app without the `lab` test mode.
    cargoExtraArgs = "--locked -p inbox-desktop --no-default-features";
    doCheck = false;

    nativeBuildInputs = [
      pkg-config
      python3 # stylo's build script
    ];
    buildInputs = runtimeLibs ++ [ sqlite ];
  };

  # vendor/blitz-dom is a patched dependency, not Crypt's own code: keep it
  # real in the stubbed source, or everything built on it fails. Skip
  # `cargo check`; only the build's artifacts are reused.
  deps = craneLib.buildDepsOnly (common // {
    dummySrc = craneLib.mkDummySrc {
      inherit src;
      extraDummyScript = ''
        rm -rf $out/vendor
        cp -r --no-preserve=mode ${src}/vendor $out/vendor
      '';
    };
    cargoCheckCommand = "true";
  });
in
craneLib.buildPackage (
  common
  // {
    cargoArtifacts = deps;

    # Tray icon: a square envelope in the bar's text colour; the upstream
    # empty outline read as a missing icon in waybar.
    patches = [ ./crypt-tray-icon.patch ];

    env.CRYPT_RELEASE_COMMIT = builtins.substring 0 8 rev;

    nativeBuildInputs = common.nativeBuildInputs ++ [
      makeWrapper
      copyDesktopItems
    ];

    desktopItems = [
      (makeDesktopItem {
        name = "ly.anoma.inbox";
        desktopName = "Crypt";
        genericName = "Mail";
        comment = "Local-first mail client";
        exec = "inbox %u";
        icon = "ly.anoma.inbox";
        categories = [ "Network" "Email" ];
        mimeTypes = [ "x-scheme-handler/mailto" "x-scheme-handler/inbox" ];
        startupWMClass = "ly.anoma.inbox";
      })
    ];

    postInstall = ''
      install -Dm644 apps/desktop/assets/Inbox-512.png $out/share/icons/hicolor/512x512/apps/ly.anoma.inbox.png
      install -Dm644 apps/desktop/assets/Inbox-192.png $out/share/icons/hicolor/192x192/apps/ly.anoma.inbox.png
      wrapProgram $out/bin/inbox --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
    '';

    meta = {
      description = "Local-first, keyboard-first mail client";
      homepage = "https://github.com/anomalyco/crypt";
      mainProgram = "inbox";
      platforms = [ "x86_64-linux" ];
    };
  }
)
