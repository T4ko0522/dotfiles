exec 9>"$XDG_RUNTIME_DIR/wallpaper-preset.lock"
flock 9

outputs=$(niri msg --json outputs)
desktop_args=()
monitors=()
while IFS= read -r -d '' monitor &&
      IFS= read -r -d '' wallpaper &&
      IFS= read -r -d '' scaling; do
  if jq -e --arg name "$monitor" '
    .[$name] | .current_mode != null and .logical != null
  ' <<< "$outputs" >/dev/null; then
    desktop_args+=(--screen-root "$monitor" --bg "$wallpaper" --scaling "$scaling")
    monitors+=("$monitor")
  fi
done < <(jq -j --arg preset "$1" '
  .[$preset][]? | .monitor, "\u0000", .wallpaper, "\u0000", .scaling, "\u0000"
' "$WALLPAPER_PRESETS_FILE")

if (( ${#desktop_args[@]} == 0 )); then
  exit 0
fi

"$WALLPAPER_ENGINE_CLI" "${WALLPAPER_PLAYBACK_ARGS[@]}" "${desktop_args[@]}" >/dev/null

exec 9>&-
exec "$WALLPAPER_REFRESH_BACKDROPS" "${monitors[@]}"
