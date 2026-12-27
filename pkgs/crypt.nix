# Crypt (anomalyco/crypt) 0.3.0 and later are written in Blood, whose compiler
# is only published for macOS arm64; upstream releases a signed Linux AppImage
# from its release service, packaged here.
{
  lib,
  stdenv,
  fetchurl,
  squashfsTools,
  makeWrapper,
  dbus,
  fontconfig,
  freetype,
  harfbuzz,
  libGL,
  libxkbcommon,
  libxcb,
  openssl,
  sqlite,
  vulkan-loader,
  wayland,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "crypt";
  version = "0.3.0";

  # Stable Linux x64 AppImage; version, URL and sha256 are published at
  # https://anoma.ly/release/crypt/desktop/stable/linux-x64-appimage/info
  src = fetchurl {
    url = "https://anoma.ly/release/crypt/files/b6543eda99b7898cc44bdf69a1eb94b7cae66db449b5db15c5a31c1597bc40d1/Crypt-linux-x64.AppImage";
    hash = "sha256-tlQ+2pm3iYzES99poeuUt8rmbbRJtdsVxaMcFZe8QNE=";
  };

  nativeBuildInputs = [
    squashfsTools
    makeWrapper
  ];

  # Loaded/dlopen()ed at runtime (Vulkan, window system); the binary itself
  # resolves libwgpu_native through its $ORIGIN/../lib/crypt RUNPATH.
  runtimeLibs = [
    dbus
    fontconfig
    freetype
    harfbuzz
    libGL
    libxkbcommon
    libxcb
    openssl
    sqlite
    vulkan-loader
    wayland
  ];

  # The FUSE-less "INBOXAI1" launcher stores the squashfs offset in the last
  # 16 bytes: 8-byte little-endian offset, then the "INBOXAI1" trailer magic.
  unpackPhase = ''
    runHook preUnpack
    offset=$(tail -c 16 "$src" | head -c 8 | od -An -tu8 | tr -d ' ')
    unsquashfs -q -n -o "$offset" -d crypt-appdir "$src"
    runHook postUnpack
  '';
  sourceRoot = "crypt-appdir";

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib/crypt $out/share
    install -m755 usr/bin/inbox $out/bin/inbox
    ln -s inbox $out/bin/inboxctl
    install -m755 usr/lib/crypt/libwgpu_native.so $out/lib/crypt/

    cp -a usr/share/crypt usr/share/fonts usr/share/icons $out/share/
    install -Dm644 usr/share/applications/ly.anoma.inbox.desktop \
      $out/share/applications/ly.anoma.inbox.desktop
    substituteInPlace $out/share/applications/ly.anoma.inbox.desktop \
      --replace-fail "Exec=inbox " "Exec=$out/bin/inbox "

    # Resources are found relative to the executable's prefix ($out/share/...).
    wrapProgram $out/bin/inbox \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath finalAttrs.runtimeLibs}

    runHook postInstall
  '';

  meta = {
    description = "Local-first, keyboard-first mail client";
    homepage = "https://github.com/anomalyco/crypt";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "inbox";
  };
})
