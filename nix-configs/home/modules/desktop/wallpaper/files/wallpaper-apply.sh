exec 9>"$XDG_RUNTIME_DIR/wallpaper-preset.lock"
flock 9

outputs=$(niri msg --json outputs)
selection=$WALLPAPER_WORKSHOP_SELECTION
[[ -r "$selection" ]] || selection=/dev/null
desktop_args=()
while IFS= read -r -d '' monitor &&
      IFS= read -r -d '' wallpaper &&
      IFS= read -r -d '' scaling; do
  if jq -e --arg name "$monitor" '
    .[$name] | .current_mode != null and .logical != null
  ' <<< "$outputs" >/dev/null; then
    desktop_args+=(--screen-root "$monitor" --bg "$wallpaper" --scaling "$scaling")
  fi
done < <(jq -j --arg preset "$1" --slurpfile selections "$selection" '
  ($selections[0] // {}) as $state
  | ($state.random // {} | keys) as $rotating
  | [$rotating[] | $state[.]] as $reserved
  | .[$preset][]?
  | select((.monitor as $monitor | $rotating | index($monitor) == null)
      and (.wallpaper as $wallpaper | $reserved | index($wallpaper) == null))
  | .monitor, "\u0000", .wallpaper, "\u0000", .scaling, "\u0000"
' "$WALLPAPER_PRESETS_FILE")

if (( ${#desktop_args[@]} == 0 )); then
  exit 0
fi

"$WALLPAPER_ENGINE_CLI" --assets-dir "$WALLPAPER_ASSETS_DIR" "${desktop_args[@]}" >/dev/null
