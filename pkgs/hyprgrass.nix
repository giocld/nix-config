{lib, fetchFromGitHub, gcc14Stdenv, meson, ninja, pkg-config, cmake, doctest, hyprland, wf-touch}: gcc14Stdenv.mkDerivation rec {
  pname = "hyprgrass";
  version = "0.8.2-unstable-2026-10-29";

  # main after the Lua callback changes; supports the Hyprland 0.57 API.
  src = fetchFromGitHub {
    owner = "horriblename";
    repo = "hyprgrass";
    rev = "b3d766cf626b5d9794e6076e78d38d0f4b3f5e89";
    hash = "sha256-3fKjMzyVIZuV5jB1XPjSGyHE/0LD2jEe56JPbolT9F0=";
  };

  # cmake is only used to find doctest; meson requires the doctest
  # dependency even when tests are not run (src/gestures/test).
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
  ] ++ hyprland.buildInputs;

  installFlags = [
    "PREFIX=$(out)"
  ];

  # Home Manager loads plugins from lib/lib<pname>.so
  postInstall = ''
    [ -f $out/lib/hyprgrass.so ] && mv $out/lib/hyprgrass.so $out/lib/libhyprgrass.so || true
  '';

  meta = with lib; {
    description = "Touchscreen gesture plugin for Hyprland";
    homepage = "https://github.com/horriblename/hyprgrass";
    license = licenses.bsd3;
    platforms = platforms.linux;
  };
}
