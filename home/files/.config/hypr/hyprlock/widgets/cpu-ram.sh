#!/bin/sh
# CPU load + temperature, RAM and swap, for the hyprlock system panel.
# CPU % is a delta between invocations (state in XDG_RUNTIME_DIR).

state="${XDG_RUNTIME_DIR:-/tmp}/hyprlock-cpu.state"

read -r _ u n s i w irq sirq st _ < /proc/stat
total=$((u + n + s + i + w + irq + sirq + st))
idle=$((i + w))

if [ -r "$state" ]; then
    read -r prev_total prev_idle < "$state"
    dt=$((total - prev_total))
    di=$((idle - prev_idle))
    if [ "$dt" -gt 0 ]; then
        cpu=$(((100 * (dt - di) + dt / 2) / dt))
    else
        cpu=0
    fi
else
    cpu=0
fi
printf '%s %s\n' "$total" "$idle" > "$state"

temp=""
for hw in /sys/class/hwmon/hwmon*; do
    [ -r "$hw/name" ] || continue
    case "$(cat "$hw/name" 2>/dev/null)" in
        k10temp|zenpower)
            raw=$(cat "$hw/temp1_input" 2>/dev/null)
            [ -n "$raw" ] && temp=$((raw / 1000))
            break
            ;;
    esac
done

bar() {
    pct=$1
    [ "$pct" -gt 100 ] && pct=100
    [ "$pct" -lt 0 ] && pct=0
    filled=$((pct * 8 / 100))
    out=""
    n=0
    while [ "$n" -lt 8 ]; do
        if [ "$n" -lt "$filled" ]; then out="$out●"; else out="$out○"; fi
        n=$((n + 1))
    done
    printf '%s' "$out"
}

set -- $(free -b | awk '/^Mem:/ {print $2, $3} /^Swap:/ {print $2, $3}')
mt=$1; mu=$2; swt=$3; swu=$4

mpct=$((mt > 0 ? mu * 100 / mt : 0))
spct=$((swt > 0 ? swu * 100 / swt : 0))

mused=$(awk -v b="$mu" 'BEGIN { printf "%.1f", b / 1073741824 }')
mtotal=$(awk -v b="$mt" 'BEGIN { printf "%.1f", b / 1073741824 }')
sused=$(awk -v b="$swu" 'BEGIN { printf "%.1f", b / 1073741824 }')
stotal=$(awk -v b="$swt" 'BEGIN { printf "%.1f", b / 1073741824 }')

printf 'CPU  %s %3d%%  %s°C\n' "$(bar "$cpu")" "$cpu" "${temp:-?}"
printf 'RAM  %s %3d%%  %s/%sG\n' "$(bar "$mpct")" "$mpct" "$mused" "$mtotal"
printf 'SWP  %s %3d%%  %s/%sG\n' "$(bar "$spct")" "$spct" "$sused" "$stotal"
