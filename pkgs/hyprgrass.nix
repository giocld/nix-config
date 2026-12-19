{
  lib,
  fetchFromGitHub,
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
  version = "0.8.2-unstable-2026-12-15";

  # main, for the Hyprland 0.57 API.
  src = fetchFromGitHub {
    owner = "horriblename";
    repo = "hyprgrass";
    rev = "e405630d86be3bc9889f79a61f00411bb1070f6e";
    hash = "sha256-3saBa8Tl+vt8AzRh4gfLDgF7qguldoL88OL9SFC8CJk=";
  };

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
