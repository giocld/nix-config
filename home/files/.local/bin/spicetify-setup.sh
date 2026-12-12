#!/usr/bin/env bash
# Copy the (read-only) Nix store Spotify install to ~/.local/share/spotify
# so spicetify can patch it, then apply the patch.
set -euo pipefail

# Find the real store binary. ~/.local/bin/spotify (the patched-client
# launcher installed by apps.nix) shadows the profile binary on PATH, so
# check every PATH hit for one that resolves into the Nix store.
BIN=""
while IFS= read -r cand; do
    resolved=$(readlink -f "$cand")
    case "$resolved" in
        /nix/store/*-spotify-*/share/spotify/spotify) BIN="$resolved"; break ;;
    esac
done < <(type -aP spotify 2>/dev/null)

if [ -z "$BIN" ]; then
    echo "Could not find the Nix store Spotify binary on PATH" >&2
    exit 1
fi

SRC=$(dirname "$BIN")
DEST="$HOME/.local/share/spotify"

mkdir -p "$DEST"
rm -rf "${DEST:?}/"*
cp -aL "$SRC/." "$DEST/"
chmod -R u+w "$DEST"

# The nixpkgs launcher wrapper execs the store binary; point it at the local
# copy so the spicetify-patched app is what actually runs.
sed -i 's|exec -a "\$0" "/nix/store/[^"]*/share/spotify/.spotify-wrapped"|exec -a "$0" "$(dirname "$0")/.spotify-wrapped"|' "$DEST/spotify"

mkdir -p "$HOME/.config/spotify"
touch "$HOME/.config/spotify/prefs"

spicetify config spotify_path "$DEST"
spicetify config prefs_path "$HOME/.config/spotify/prefs"
spicetify backup apply
spicetify apply

# Stamp the store install this copy was patched from, so the launcher
# wrapper knows it is up to date.
echo "$SRC" > "$DEST/.patched-store"

echo "Done. Launch Spotify with: $DEST/spotify"
