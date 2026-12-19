{
  lib,
  rustPlatform,
  fetchFromGitHub,
}:
let
  src = fetchFromGitHub {
    owner = "giocld";
    repo = "deltatune";
    rev = "efcabad60b1cbf3dc55f31359db82a6e404355e1";
    hash = "sha256-X91wlcGKj4ezzro7ERuYydWUeVP0HFVZcv/fgYZWB6I=";
  };
in
rustPlatform.buildRustPackage {
  pname = "deltatune";
  version = "2.0.0";
  inherit src;

  cargoLock.lockFile = "${src}/Cargo.lock";

  postInstall = ''
    install -Dm644 Settings.json $out/share/deltatune/Settings.json
    mkdir -p $out/libexec
    mv $out/bin/deltatune $out/libexec/deltatune

    cat > $out/bin/deltatune <<'EOF'
    #!/bin/sh
    set -eu
    runtime="''${XDG_DATA_HOME:-$HOME/.local/share}/deltatune"
    mkdir -p "$runtime"
    if [ ! -e "$runtime/Settings.json" ]; then
      install -m644 "${placeholder "out"}/share/deltatune/Settings.json" "$runtime/Settings.json"
    fi
    exec "${placeholder "out"}/libexec/deltatune" "$@"
    EOF
    chmod +x $out/bin/deltatune
  '';

  meta = {
    description = "Event-driven DELTARUNE-style now-playing overlay for Hyprland/wlr-layer-shell";
    homepage = "https://github.com/giocld/deltatune";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "deltatune";
  };
}
