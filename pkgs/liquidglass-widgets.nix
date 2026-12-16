{
  lib,
  stdenv,
  fetchFromGitHub,
  jq,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "liquidglass-kde-widgets";
  version = "1.3-unstable-2026-12-10";

  src = fetchFromGitHub {
    owner = "jaxparrow07";
    repo = "liquidglass-kde-widgets";
    rev = "3d8e15cefabce15b8fe9d2799e79c33e91b5a5bd";
    hash = "sha256-J73EytKN9b8LCqXFgRRnDzxsKxC1Z8YjAwZv3pSACfw=";
  };

  nativeBuildInputs = [ jq ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share/plasma/plasmoids"

    # Widgets symlink shared QML/fonts/icons into 1-common with
    # ../../../../../1-common, so it must sit next to plasmoids/.
    cp -a 1-common "$out/share/plasma/1-common"

    for dir in packages/*/; do
      case "$(basename "$dir")" in
        test-*) continue ;;
      esac

      id="$(jq -r '.KPlugin.Id' "$dir/metadata.json")"
      mkdir -p "$out/share/plasma/plasmoids/$id"
      cp -a "$dir"/. "$out/share/plasma/plasmoids/$id/"
    done

    # The weather-panel widget links to a sibling named "weather", not to the
    # plugin ID, so resolve those links against the real weather package.
    ln -s com.jaxparrow07.macoswidgets.weather \
      "$out/share/plasma/plasmoids/weather"
    find "$out/share/plasma/plasmoids/com.jaxparrow07.macoswidgets.weatherpanel" \
      -type l | while read -r link; do
      target="$(readlink -f "$link")"
      rm "$link"
      cp -a "$target" "$link"
    done
    rm "$out/share/plasma/plasmoids/weather"

    runHook postInstall
  '';

  meta = {
    description = "macOS Tahoe / iOS-style liquid glass widgets for KDE Plasma 6";
    homepage = "https://github.com/jaxparrow07/liquidglass-kde-widgets";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
})
