{ lib, inputs }:
let
  all = import ./workarounds.nix { inherit lib inputs; };
  toOverlay =
    name: w: final: prev:
    lib.mapAttrs (
      _: pkg: lib.warnIf (w.expired prev) "workaround '${name}' looks obsolete, see ${w.url}" pkg
    ) (w.overlay final prev);
in
{
  meta = lib.mapAttrs (
    _: w:
    removeAttrs w [
      "overlay"
      "expired"
    ]
  ) all;
  overlay = lib.composeManyExtensions (lib.mapAttrsToList toOverlay all);
  overlayWithout =
    name: lib.composeManyExtensions (lib.mapAttrsToList toOverlay (removeAttrs all [ name ]));
}
