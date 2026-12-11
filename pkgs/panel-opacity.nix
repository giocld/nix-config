{ lib, stdenv }:

stdenv.mkDerivation {
  pname = "panel-opacity";
  version = "1.0";

  dontUnpack = true;

  installPhase = ''
        runHook preInstall

        mkdir -p "$out/share/kwin/scripts/panelopacity/contents/code"

        cat > "$out/share/kwin/scripts/panelopacity/metadata.json" <<'EOF'
    {
      "KPlugin": {
        "Id": "panelopacity",
        "Name": "Panel Opacity",
        "Description": "Lighter liquid-glass Plasma panels",
        "EnabledByDefault": true,
        "License": "MIT",
        "Version": "1.0"
      },
      "X-Plasma-API": "javascript",
      "X-Plasma-MainScript": "code/main.js"
    }
    EOF

        cat > "$out/share/kwin/scripts/panelopacity/contents/code/main.js" <<'EOF'
    function apply(w) {
        if (w && w.resourceClass === "plasmashell" && w.windowType === 2) {
            w.opacity = 0.72;
        }
    }

    workspace.windowList().forEach(apply);
    workspace.windowAdded.connect(apply);
    EOF

        runHook postInstall
  '';

  meta = {
    description = "KWin script that lowers Plasma panel window opacity";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
