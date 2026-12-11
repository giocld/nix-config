#!/usr/bin/env bash
# One-line weather, cached for 15 minutes. wttr.in auto-locates by IP.

cache="${XDG_CACHE_HOME:-$HOME/.cache}/hyprlock-weather"
now=$(date +%s)

if [ -r "$cache" ]; then
    read -r ts cached < "$cache"
    if [ -n "$ts" ] && [ $((now - ts)) -lt 900 ]; then
        echo "$cached"
        exit 0
    fi
fi

raw=$(curl -fsS --max-time 4 'https://wttr.in/?format=%t|%C' 2>/dev/null | tr -d '\r\n')
if [ -n "$raw" ]; then
    temp=${raw%%|*}
    cond=${raw#*|}
    cond=${cond:0:16}
    out="WX   $temp  $cond"
    mkdir -p "$(dirname "$cache")"
    printf '%s %s\n' "$now" "$out" > "$cache"
    echo "$out"
    exit 0
fi

if [ -r "$cache" ]; then
    read -r _ cached < "$cache"
    [ -n "$cached" ] && { echo "$cached"; exit 0; }
fi

echo "WX   --"
