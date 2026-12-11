{ lib, stdenv, fetchFromGitHub }:

stdenv.mkDerivation (finalAttrs: {
  pname = "sumac-icons";
  version = "0-unstable-2024-04-03";

  src = fetchFromGitHub {
    owner = "doncsugar";
    repo = "sumac-theme";
    rev = "2a7641866350a4ced2c96d8e8549584daf446051";
    hash = "sha256-v6iNN+O7c1V9/RHzM/4VgThkmlEnoBY6LUjvlgdro3k=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    # Sumac's glassy Plasma desktop styles, used for the panels/popups.
    mkdir -p "$out/share/plasma/desktoptheme"
    cp -a plasma-styles/sumac-day-plasma "$out/share/plasma/desktoptheme/"
    cp -a plasma-styles/sumac-night-plasma "$out/share/plasma/desktoptheme/"

    for theme in Sumac-Day Sumac-Night; do
      mkdir -p "$out/share/icons/$theme"
      cp -a icon-packs/src/* "$out/share/icons/$theme/"
      cp -a "icon-packs/$theme/"* "$out/share/icons/$theme/"

      # genthemes.sh: @2x directory aliases.
      (
        cd "$out/share/icons/$theme"
        find . -maxdepth 1 -mindepth 1 -type d | while read -r dir; do
          base="$(basename "$dir")"
          ln -sfn "$base" "$base@2x"
        done
      )
    done

    runHook postInstall
  '';

  meta = {
    description = "Sumac Molten Glass Day/Night icon themes (WhiteSur extension)";
    homepage = "https://github.com/doncsugar/sumac-theme";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
  };
})
