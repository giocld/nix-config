#!/usr/bin/env bash
# Waybar cat: runs faster with CPU load, falls asleep when idle. Pure bash
# builtins, so the loop forks no processes (each fork is a CPU wakeup).
set -euo pipefail

AWAKE_FRAMES=(A B C D E)
SLEEP_FRAMES=(G H I J K L M N)
SLEEP_AFTER=4 # idle cycles before the cat falls asleep

# `read -t` on a pipe that never delivers data is a sleep without forking.
exec {sleep_fd}<> <(:)
nap() { read -rt "$1" -u "$sleep_fd" || true; }

read_cpu() {
  local _ user nice sys idle
  read -r _ user nice sys idle _ </proc/stat
  active=$((user + nice + sys))
  total=$((active + idle))
}

read_cpu
prev_active=$active prev_total=$total
count=0

while true; do
  read_cpu
  delta_active=$((active - prev_active))
  delta_total=$((total - prev_total))
  prev_active=$active prev_total=$total

  # Utilization in per-mille.
  util=0
  if ((delta_total > 0 && delta_active >= 0)); then
    util=$((delta_active * 1000 / delta_total))
  fi

  # Frame time: 0.22s idle down to 0.12s at full load.
  ms=$((220 - util / 10))
  printf -v speed '0.%03d' "$ms"

  if ((util < 20)); then
    count=$((count + 1))
  else
    count=0
  fi

  if ((count >= SLEEP_AFTER)); then
    frames=("${SLEEP_FRAMES[@]}")
  else
    frames=("${AWAKE_FRAMES[@]}")
  fi

  for frame in "${frames[@]}"; do
    echo "$frame"
    nap "$speed"
  done
done
