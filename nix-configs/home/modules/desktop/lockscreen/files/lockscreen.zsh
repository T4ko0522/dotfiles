restore_monitors() {
  for monitor in "${secondary_monitors[@]}"; do
    niri msg output "$monitor" on || true
  done
}

trap restore_monitors EXIT HUP INT TERM

for monitor in "${secondary_monitors[@]}"; do
  niri msg output "$monitor" off || true
done
if hyprlock --config "$LOCKSCREEN_CONFIG"; then
  lock_status=0
else
  lock_status=$?
fi

restore_monitors
trap - EXIT HUP INT TERM

if [ "$lock_status" -eq 0 ]; then
  "$LOCKSCREEN_RESTORE_WALLPAPER"
fi

exit "$lock_status"
