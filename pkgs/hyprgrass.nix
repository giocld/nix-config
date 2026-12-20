{
  lib,
  src,
  gcc14Stdenv,
  meson,
  ninja,
  pkg-config,
  cmake,
  doctest,
  hyprland,
  wf-touch,
}:

gcc14Stdenv.mkDerivation {
  pname = "hyprgrass";
  version = "0.8.2-unstable-2026-12-19";

  # main, for the Hyprland 0.57 API.
  inherit src;

  # cmake only finds doctest, which meson requires even with tests off.
  dontUseCmakeConfigure = true;
  doCheck = false;

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
    cmake
    doctest
  ];

  buildInputs = [
    hyprland.dev
    wf-touch
  ]
  ++ hyprland.buildInputs;

  installFlags = [
    "PREFIX=$(out)"
  ];

  # Home Manager loads plugins from lib/lib<pname>.so
  postInstall = ''
    [ -f $out/lib/hyprgrass.so ] && mv $out/lib/hyprgrass.so $out/lib/libhyprgrass.so || true
  '';

  meta = {
    description = "Touchscreen gesture plugin for Hyprland";
    homepage = "https://github.com/horriblename/hyprgrass";
    license = lib.licenses.bsd3;
    platforms = lib.platforms.linux;
  };
}
