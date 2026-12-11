#!/usr/bin/env bash
# One-line MPRIS now-playing with a dot progress bar.

if ! command -v playerctl >/dev/null 2>&1; then
    echo "NOW  ○ nothing playing"
    exit 0
fi

status=$(playerctl status 2>/dev/null) || { echo "NOW  ○ nothing playing"; exit 0; }
case "$status" in
    Playing|Paused) ;;
    *) echo "NOW  ○ nothing playing"; exit 0 ;;
esac

artist=$(playerctl metadata artist 2>/dev/null)
title=$(playerctl metadata title 2>/dev/null)
[ -z "$title" ] && title=$(playerctl metadata xesam:title 2>/dev/null)
[ -z "$artist" ] && artist="unknown"

artist=${artist:0:14}
title=${title:0:20}

mark="▶"
[ "$status" = "Paused" ] && mark="="

pos=$(playerctl position 2>/dev/null | cut -d. -f1)
[ -z "$pos" ] && pos=0
len_us=$(playerctl metadata mpris:length 2>/dev/null)
[ -z "$len_us" ] && len_us=0
len=$((len_us / 1000000))

if [ "$len" -gt 0 ]; then
    pct=$((pos * 100 / len))
    [ "$pct" -gt 100 ] && pct=100
    [ "$pct" -lt 0 ] && pct=0
    filled=$((pct * 8 / 100))
    bar=""
    n=0
    while [ "$n" -lt 8 ]; do
        if [ "$n" -lt "$filled" ]; then bar="$bar●"; else bar="$bar○"; fi
        n=$((n + 1))
    done
    printf 'NOW  %s %s - %s  %s %d:%02d/%d:%02d\n' \
        "$mark" "$artist" "$title" "$bar" \
        $((pos / 60)) $((pos % 60)) $((len / 60)) $((len % 60))
else
    printf 'NOW  %s %s - %s\n' "$mark" "$artist" "$title"
fi
