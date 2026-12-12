{ lib, stdenvNoCC, fetchzip }:

# OpenMono (anomalyco/openmono), Nerd Fonts-patched build. Family: "OpenMono Nerd".
stdenvNoCC.mkDerivation rec {
  pname = "openmono-nerd";
  version = "1.002";

  src = fetchzip {
    url = "https://github.com/anomalyco/openmono/releases/download/v${version}/OpenMonoNerd-${version}.zip";
    hash = "sha256-5XKNdtEeVDp7WaiW2OK2cNtpyLNQMzERfohdB0RrL+k=";
  };

  installPhase = ''
    runHook preInstall
    install -Dm644 ttf/*.ttf -t $out/share/fonts/truetype/openmono
    runHook postInstall
  '';

  meta = {
    description = "OpenMono monospace font, Nerd Fonts patched";
    homepage = "https://github.com/anomalyco/openmono";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
}
