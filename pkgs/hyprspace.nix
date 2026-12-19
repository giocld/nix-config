{
  lib,
  fetchFromGitHub,
  gcc14Stdenv,
  meson,
  ninja,
  pkg-config,
  hyprland,
  pixman,
  libdrm,
}:

gcc14Stdenv.mkDerivation {
  pname = "Hyprspace";
  version = "0.1+date=2026-10-30";

  src = fetchFromGitHub {
    owner = "KZDKM";
    repo = "Hyprspace";
    # main, pinned for the Hyprland 0.57 API.
    rev = "8345bf6f623d486ca3f87f416ccf1412416eef08";
    hash = "sha256-4b3RPW+fEP0HLFFnY3JnRgeAspgpWa1Cjzlq3UKmQLk=";
  };

  # meson.build globs all *.cpp under the source root, including the in-tree
  # build dir, where newer meson writes and deletes
  # meson-private/sanity_check_for_cpp.cpp; the glob must skip ./build.
  postPatch = ''
    substituteInPlace meson.build \
      --replace-fail "'find', '.', '-name', '*.cpp', check: true" "'find', '.', '-name', '*.cpp', '-not', '-path', './build/*', check: true"
  '';

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
  ];

  buildInputs = [
    hyprland.dev
    pixman
    libdrm
  ]
  ++ hyprland.buildInputs;

  installFlags = [
    "PREFIX=$(out)"
  ];

  postInstall = ''
    [ -f $out/lib/Hyprspace.so ] && mv $out/lib/Hyprspace.so $out/lib/libHyprspace.so || true
  '';

  meta = {
    description = "Workspace overview plugin for Hyprland";
    homepage = "https://github.com/KZDKM/Hyprspace";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}
