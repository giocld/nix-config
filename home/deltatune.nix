{ deltatune, pkgs, ... }:

let
  # DeltaTune's overlay is part of the Hyprland session. Under KDE it should
  # simply not start; exiting 0 keeps Restart=on-failure from looping.
  deltatuneGuard = pkgs.writeShellScript "deltatune-guard" ''
    if [ "$XDG_CURRENT_DESKTOP" = "KDE" ]; then
      echo "deltatune: KDE session, not starting" >&2
      exit 0
    fi

    export XDG_CURRENT_DESKTOP=Hyprland
    exec ${deltatune}/bin/deltatune
  '';
in
{
  systemd.user.services.deltatune = {
    Unit = {
      Description = "DeltaTune now-playing overlay (one instance per monitor)";
      After = [
        "default.target"
        "pipewire.service"
      ];
      Wants = [ "pipewire.service" ];
    };

    Service = {
      Type = "simple";
      ExecStart = deltatuneGuard;
      Environment = [
        "DISPLAY=:0"
        "WAYLAND_DISPLAY=wayland-1"
      ];
      Restart = "on-failure";
      RestartSec = 3;
    };

    Install.WantedBy = [ "default.target" ];
  };
}
