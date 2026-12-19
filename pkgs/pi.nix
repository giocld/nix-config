{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  libxcb,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "pi";
  version = "1.10.0";

  src = fetchurl {
    url = "https://github.com/earendil-works/pi/releases/download/v${finalAttrs.version}/pi-linux-x64.tar.gz";
    hash = "sha256-nTq2PIj5l0t0UmsgZZL1Cy725YWKUBbRdKAjSyimvYI=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    libxcb
  ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/pi $out/bin
    cp -r . $out/share/pi/
    cat > $out/bin/pi <<EOF
    #!/bin/sh
    exec $out/share/pi/pi "\$@"
    EOF
    chmod +x $out/bin/pi $out/share/pi/pi
    runHook postInstall
  '';

  meta = {
    description = "AI agent toolkit: unified LLM API, agent loop, TUI, coding agent CLI";
    homepage = "https://github.com/earendil-works/pi";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "pi";
  };
})
