#!/bin/sh
# Battery readout for the hyprlock label (kept tiny: no upower/acpi).
bat=/sys/class/power_supply/BAT0
[ -r "$bat/capacity" ] || exit 0

capacity=$(cat "$bat/capacity")
status=$(cat "$bat/status" 2>/dev/null)

case "$status" in
  Charging) suffix=" +" ;;
  Discharging) suffix=" -" ;;
  *) suffix="" ;;
esac

printf '%s%%%s\n' "$capacity" "$suffix"
