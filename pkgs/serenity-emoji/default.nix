{
  lib,
  stdenv,
}:

stdenv.mkDerivation {
  pname = "serenity-emoji";
  version = "0.1";

  src = ./serenity-emoji.ttf;

  dontBuild = true;
  dontConfigure = true;
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 --target $out/share/fonts/truetype $src
    runHook postInstall
  '';

  meta = {
    description = "serenityos emoji font";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
}
