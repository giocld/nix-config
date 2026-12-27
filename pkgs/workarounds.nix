# Temporary fixes only. Permanent customisations belong in default.nix.
{ lib, inputs }:
{
  iio-hyprland = {
    # TODO: remove when https://github.com/JeanSchoeller/iio-hyprland ships in nixpkgs >= 0-unstable-2026-11-24 (added 2026-12-19)
    kind = "version-bump"; # build-fix | version-bump | runtime-fix
    url = "https://github.com/JeanSchoeller/iio-hyprland";
    added = "2026-12-19";
    reviewBy = "2027-01-18";
    reason = "nixpkgs' snapshot emits `hyprctl keyword`, which newer Hyprland rejects";
    # For a build-fix at an unchanged version, use `prev: false`; the weekly build decides.
    expired = prev: lib.versionAtLeast prev.iio-hyprland.version "0-unstable-2026-11-24";
    overlay = final: prev: {
      iio-hyprland = prev.iio-hyprland.overrideAttrs {
        version = "0-unstable-2026-11-24";
        src = inputs.iio-hyprland-src;
      };
    };
  };
}
