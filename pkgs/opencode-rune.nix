{ lib
, stdenv
, fetchurl
, dpkg
, autoPatchelfHook
, makeWrapper
, alsa-lib
, fontconfig
, libxkbcommon
, wayland
, vulkan-loader
, libglvnd
, libx11
, libxcursor
, libxi
, libxcb
, libxext
, libxrandr
, libxrender
, libxfixes
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "opencode-rune";
  version = "0.0.0-dev-578";

  # Alpha dev build published by the OpenCode team. To upgrade, from the repo
  # root run:
  #   nix run .#update-opencode-rune
  # It finds the newest GitHub release, rewrites `version` and `hash` below,
  # and builds the package to verify it. Manual fallback: fetch the new .deb's
  # SRI with `nix store prefetch-file --hash-type sha256 --json <url>`.
  src = fetchurl {
    url = "https://github.com/anomalyco/opencode-rune/releases/download/v${finalAttrs.version}/OpenCode-Rune-${finalAttrs.version}-linux-x64.deb";
    hash = "sha256-IX3ImqjcBryWUuMxrGjROk61clof8xrjXLgXrA+BbYg=";
  };

  # Upstream only ships a Debian package for Linux. Pull it apart with dpkg
  # instead of pulling in an FHS environment.
  nativeBuildInputs = [ dpkg autoPatchelfHook makeWrapper ];

  buildInputs = [ stdenv.cc.cc.lib ];

  # The desktop binary dlopen()s these at runtime; they are not DT_NEEDED, so
  # autoPatchelfHook can't see them. The UI renders through wgpu/Vulkan; the
  # rest back the windowing system, input and fonts.
  runtimeLibs = [
    alsa-lib
    fontconfig
    libxkbcommon
    wayland
    vulkan-loader
    libglvnd
    libx11
    libxcursor
    libxi
    libxcb
    libxext
    libxrandr
    libxrender
    libxfixes
  ];

  unpackCmd = "dpkg-deb --extract $curSrc .";

  # dpkg lays everything under ./usr; keep the extraction root instead of
  # letting stdenv move into the single top-level directory.
  sourceRoot = ".";

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share
    install -m755 usr/bin/opencode-rune $out/bin/opencode-rune

    cp -a usr/share/opencode-rune $out/share/
    # Drop the bundled sidecar CLI so Rune falls back to the system `opencode`
    # on PATH. With the bundled one, Rune (1) demands an exact version match
    # and kills any background service started by the TUI, and (2) copies the
    # CLI to ~/.local/share/rune-opencode/cli/<version>/ and reuses that copy
    # until the version changes; after a rebuild + GC its ELF interpreter (an
    # old glibc store path) is gone, so spawning it fails with ENOENT.
    rm $out/share/opencode-rune/opencode-cli $out/share/opencode-rune/opencode-cli.version
    cp -a usr/share/applications $out/share/
    cp -a usr/share/icons $out/share/

    # Launch by absolute path so the entry works in sessions whose PATH does
    # not include ~/.nix-profile/bin.
    substituteInPlace $out/share/applications/opencode-rune.desktop \
      --replace-fail "Exec=opencode-rune" "Exec=$out/bin/opencode-rune"

    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/opencode-rune \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath finalAttrs.runtimeLibs}
  '';

  meta = {
    description = "OpenCode (Rune) native desktop client";
    homepage = "https://github.com/anomalyco/opencode-rune";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "opencode-rune";
  };
})
