#!/usr/bin/env bash
# GitHub contribution graph as dots, cached for an hour.

user=giocld
cache="${XDG_CACHE_HOME:-$HOME/.cache}/hyprlock-github.html"

if [ ! -s "$cache" ] || [ -n "$(find "$cache" -mmin +60 2>/dev/null)" ]; then
    tmp=$(mktemp)
    if curl -fsSL --max-time 8 "https://github.com/users/$user/contributions" -o "$tmp" \
        && grep -q 'data-level' "$tmp"; then
        mkdir -p "$(dirname "$cache")"
        mv "$tmp" "$cache"
    else
        rm -f "$tmp"
    fi
fi
[ -s "$cache" ] || exit 0

# Each cell's id is contribution-day-component-<weekday>-<week>.
grep -o '<td[^>]*data-level[^>]*>' "$cache" \
    | sed -nE 's/.*contribution-day-component-([0-9]+)-([0-9]+).*/\1 \2 &/p' \
    | sed -nE 's/^([0-9]+) ([0-9]+) .*data-level="([0-4])".*/\1 \2 \3/p' \
    | awk '
        BEGIN { a[0] = "15%"; a[1] = "40%"; a[2] = "60%"; a[3] = "80%"; a[4] = "100%" }
        { lvl[$1, $2] = $3; if ($2 > weeks) weeks = $2 }
        END {
            for (r = 0; r < 7; r++) {
                line = ""
                for (c = 0; c <= weeks; c++) {
                    cell = ((r, c) in lvl) ? "<span alpha=\"" a[lvl[r, c]] "\">●</span>" : " "
                    line = line (c ? " " : "") cell
                }
                print line
            }
        }'

total=$(tr -s ' \n' ' ' < "$cache" | grep -oE '[0-9,]+ contributions? in the last year' | head -n 1)
[ -n "$total" ] && printf '\n<span alpha="60%%">%s</span>\n' "$total"
exit 0