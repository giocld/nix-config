#!/usr/bin/env bash
# Waybar cat: runs faster with CPU load, falls asleep when idle. Pure bash
# builtins (no forks), and while asleep it wakes only every 2s so the CPU
# can stay in deep idle.
set -euo pipefail

AWAKE_FRAMES=(A B C D E)
SLEEP_FRAMES=(G H I J K L M N)
SLEEP_AFTER=4      # idle awake cycles before the cat falls asleep
IDLE_PERMILLE=20   # below 2% CPU counts as idle
ASLEEP_FRAME=2     # seconds per frame while asleep

# `read -t` on a pipe that never delivers data is a sleep without forking.
exec {sleep_fd}<> <(:)
nap() { read -rt "$1" -u "$sleep_fd" || true; }

prev_active=0 prev_total=0
# Sets $util: CPU use in per-mille since the previous call.
sample_cpu() {
  local _ user nice sys idle active total
  read -r _ user nice sys idle _ </proc/stat
  active=$((user + nice + sys))
  total=$((active + idle))
  util=0
  if ((total > prev_total && active >= prev_active)); then
    util=$(((active - prev_active) * 1000 / (total - prev_total)))
  fi
  prev_active=$active prev_total=$total
}

sample_cpu
idle_cycles=0

while true; do
  if ((idle_cycles >= SLEEP_AFTER)); then
    # Asleep: slow frames, wake as soon as there is load.
    for frame in "${SLEEP_FRAMES[@]}"; do
      echo "$frame"
      nap "$ASLEEP_FRAME"
      sample_cpu
      if ((util >= IDLE_PERMILLE)); then
        idle_cycles=0
        break
      fi
    done
    continue
  fi

  # Awake: 0.22s per frame when idle, down to 0.12s at full load.
  sample_cpu
  printf -v speed '0.%03d' $((220 - util / 10))
  if ((util < IDLE_PERMILLE)); then
    idle_cycles=$((idle_cycles + 1))
  else
    idle_cycles=0
  fi

  for frame in "${AWAKE_FRAMES[@]}"; do
    echo "$frame"
    nap "$speed"
  done
done
