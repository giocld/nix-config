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

  # Alpha dev build from GitHub releases. Update with
  # `nix run .#update-opencode-rune`; manual fallback: `nix store prefetch-file
  # --hash-type sha256 --json <url>` for the hash.
  src = fetchurl {
    url = "https://github.com/anomalyco/opencode-rune/releases/download/v${finalAttrs.version}/OpenCode-Rune-${finalAttrs.version}-linux-x64.deb";
    hash = "sha256-IX3ImqjcBryWUuMxrGjROk61clof8xrjXLgXrA+BbYg=";
  };

  # Upstream ships only a Debian package; unpack it with dpkg instead of an
  # FHS environment.
  nativeBuildInputs = [ dpkg autoPatchelfHook makeWrapper ];

  buildInputs = [ stdenv.cc.cc.lib ];

  # dlopen()ed at runtime, so autoPatchelfHook cannot see them. wgpu/Vulkan
  # does the rendering; the rest back windowing, input and fonts.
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

  # dpkg extracts everything under ./usr; keep the extraction root.
  sourceRoot = ".";

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share
    install -m755 usr/bin/opencode-rune $out/bin/opencode-rune

    cp -a usr/share/opencode-rune $out/share/
    # Drop the bundled sidecar CLI so Rune uses the system `opencode`: the
    # bundled one demands an exact version match, and its cached copy in
    # ~/.local/share/rune-opencode breaks after a GC (its interpreter is gone).
    rm $out/share/opencode-rune/opencode-cli $out/share/opencode-rune/opencode-cli.version
    cp -a usr/share/applications $out/share/
    cp -a usr/share/icons $out/share/

    # Launch by absolute path so the entry works in sessions without
    # ~/.nix-profile/bin on PATH.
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
