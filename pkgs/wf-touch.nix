{
  lib,
  stdenv,
  fetchFromGitHub,
  pkg-config,
  meson,
  cmake,
  ninja,
  glm,
}:

stdenv.mkDerivation {
  pname = "wf-touch";
  version = "0-unstable-2025-06-10";

  # Pinned for hyprgrass: newer wf-touch changed the gesture-action signatures
  # (exceeds_tolerance), which breaks that build.
  src = fetchFromGitHub {
    owner = "WayfireWM";
    repo = "wf-touch";
    rev = "8974eb0f6a65464b63dd03b842795cb441fb6403";
    hash = "sha256-MjsYeKWL16vMKETtKM5xWXszlYUOEk3ghwYI85Lv4SE=";
  };

  # Generate wf-touch.pc so hyprgrass's meson can dependency() it.
  patches = [ ./wf-touch.patch ];

  nativeBuildInputs = [
    meson
    pkg-config
    cmake
    ninja
  ];
  propagatedBuildInputs = [ glm ];

  mesonBuildType = "release";

  mesonFlags = [ "-Dtests=disabled" ];

  outputs = [
    "out"
    "dev"
  ];

  meta = {
    homepage = "https://github.com/WayfireWM/wf-touch";
    license = lib.licenses.mit;
    description = "Touchscreen gesture library";
    platforms = lib.platforms.linux;
  };
}
