{
  lib,
  rustPlatform,
  stdenv,
}:
rustPlatform.buildRustPackage {
  pname = "deltatune";
  version = "2.0.0";

  src = lib.fileset.toSource {
    root = ./deltatune;
    fileset = lib.fileset.unions [
      ./deltatune/Cargo.toml
      ./deltatune/Cargo.lock
      ./deltatune/src
      ./deltatune/Content
      ./deltatune/Settings.json
    ];
  };

  cargoLock.lockFile = ./deltatune/Cargo.lock;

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
    homepage = "https://github.com/Toastworth/DeltaTune";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "deltatune";
  };
}
