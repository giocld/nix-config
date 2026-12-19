{
  lib,
  stdenv,
  fetchurl,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "pywalfox-extension";
  version = "2.1.1";

  src = fetchurl {
    url = "https://addons.mozilla.org/firefox/downloads/file/4834767/pywalfox-${finalAttrs.version}.xpi";
    hash = "sha256-t6eobR1JqDCXWM4dOEkpdavgemHjeI4tkTxwpNB3WLQ=";
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    dir="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
    mkdir -p "$dir"
    cp "$src" "$dir/pywalfox@frewacom.org.xpi"
    runHook postInstall
  '';

  meta = {
    description = "Pywalfox browser extension (LibreWolf/Firefox)";
    homepage = "https://github.com/Frewacom/pywalfox";
    license = lib.licenses.mpl20;
    platforms = lib.platforms.linux;
  };
})
