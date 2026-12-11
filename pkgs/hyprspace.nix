{lib, fetchFromGitHub, gcc14Stdenv, meson, ninja, pkg-config, hyprland, pixman, libdrm, libinput}: gcc14Stdenv.mkDerivation rec {
  pname = "Hyprspace";
  version = "0.1+date=2026-10-30";

  src = fetchFromGitHub {
    owner = "KZDKM";
    repo = "Hyprspace";
    # main: "Chase hyprland 0.57" + the 0.57.0 hyprpm pin.
    rev = "8345bf6f623d486ca3f87f416ccf1412416eef08";
    hash = "sha256-4b3RPW+fEP0HLFFnY3JnRgeAspgpWa1Cjzlq3UKmQLk=";
  };

  # Hyprspace's meson.build globs all *.cpp under the source root, which
  # includes the meson build dir nixpkgs creates inside it. Newer meson
  # writes (and later deletes) meson-private/sanity_check_for_cpp.cpp there,
  # so the glob must skip ./build or ninja fails on the missing file.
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
  ] ++ hyprland.buildInputs;

  installFlags = [
    "PREFIX=$(out)"
  ];

  postInstall = ''
    [ -f $out/lib/Hyprspace.so ] && mv $out/lib/Hyprspace.so $out/lib/libHyprspace.so || true
  '';

  meta = with lib; {
    description = "Workspace overview plugin for Hyprland";
    homepage = "https://github.com/KZDKM/Hyprspace";
    license = licenses.gpl2Only;
    platforms = platforms.linux;
  };
}
