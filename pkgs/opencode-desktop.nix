{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  patchelf,
  autoPatchelfHook,
  alsa-lib,
  dbus,
  fontconfig,
  libGL,
  libxkbcommon,
  wayland,
  vulkan-loader,
  libx11,
  libxcursor,
  libxi,
  libxcb,
  libxext,
  libxrandr,
  libxrender,
  libxfixes,
  openssl,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "opencode-desktop";
  version = "0.0.0-dev-1470";

  # Official dev-channel build of OpenCode Desktop (the Rune client, now part of
  # anomalyco/opencode's dev branch). Version and URL are published at
  # https://opencode.ai/update/api/dev/desktop/opencode/ and can be updated with
  # `nix run .#update-opencode-desktop`.
  src = fetchurl {
    url = "https://opencode.ai/files/bin/${finalAttrs.version}/opencode-desktop-linux-amd64.deb";
    hash = "sha256-qyfv58WhXUA8TYvGiZV5A4oqGb6+r6pdlhtNJsXHlJo=";
  };

  # Upstream ships a Debian package; unpack it with dpkg instead of an FHS
  # environment.
  nativeBuildInputs = [ dpkg autoPatchelfHook patchelf ];

  buildInputs = [ stdenv.cc.cc.lib ];

  # dlopen()ed at runtime, so autoPatchelfHook cannot see them. This matches
  # upstream's nix/desktop.nix runtime set (plus a couple older libs).
  runtimeLibs = [
    alsa-lib
    dbus
    fontconfig
    libGL
    libxkbcommon
    wayland
    vulkan-loader
    libx11
    libxcursor
    libxi
    libxcb
    libxext
    libxrandr
    libxrender
    libxfixes
    openssl
  ];

  unpackCmd = "dpkg-deb --extract $curSrc .";

  # dpkg extracts everything under ./usr; keep the extraction root.
  sourceRoot = ".";

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share
    install -m755 usr/bin/opencode-dev $out/bin/opencode-dev

    # Keep the bundled CLI: it is staged (copied) into user data at runtime, so
    # it is GC-safe and matches this desktop build exactly.
    cp -a usr/share/opencode-dev $out/share/
    cp -a usr/share/applications $out/share/
    cp -a usr/share/icons $out/share/
    cp -a usr/share/doc $out/share/

    # Launch by absolute path so the entry works in sessions without
    # ~/.nix-profile/bin on PATH.
    substituteInPlace $out/share/applications/ai.opencode.desktop.dev.desktop \
      --replace-fail "Exec=/usr/bin/opencode-dev" "Exec=$out/bin/opencode-dev"

    runHook postInstall
  '';

  postFixup = ''
    patchelf --add-rpath "${lib.makeLibraryPath finalAttrs.runtimeLibs}" \
      $out/bin/opencode-dev
  '';

  meta = {
    description = "OpenCode Desktop (dev channel, native Rune client)";
    homepage = "https://github.com/anomalyco/opencode";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "opencode-dev";
  };
})
