# Notes vault: ~/notes (markdown + git), shared between nvim (lua/sidenotes.lua)
# and Obsidian (pen/Excalidraw). A systemd user timer auto-commits and pushes.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  notesDir = "${config.home.homeDirectory}/notes";
  git = lib.getExe pkgs.git;

  notes-sync = pkgs.writeShellScriptBin "notes-sync" ''
    cd "${notesDir}" 2>/dev/null || exit 0
    [ -d .git ] || exit 0
    ${git} add -A
    ${git} diff --cached --quiet && exit 0
    ${git} commit -qm "notes: auto-sync $(date '+%F %T')"
    ${git} push -q 2>/dev/null || true
  '';
in
{
  home.packages = with pkgs; [
    obsidian
    rnote
    notes-sync
  ];

  # Electron apps (Obsidian) native Wayland
  home.sessionVariables.NIXOS_OZONE_WL = "1";

  systemd.user.services.notes-sync = {
    Unit.Description = "Auto-commit and push the notes vault";
    Service = {
      Type = "oneshot";
      ExecStart = "${notes-sync}/bin/notes-sync";
    };
  };

  systemd.user.timers.notes-sync = {
    Timer = {
      OnCalendar = "*:0/10";
      Persistent = true;
      Unit = "notes-sync.service";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
