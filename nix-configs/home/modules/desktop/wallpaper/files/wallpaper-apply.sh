exec 9>"$XDG_RUNTIME_DIR/wallpaper-preset.lock"
flock 9

outputs=$(niri msg --json outputs)
desktop_args=()
captures=()
while IFS= read -r -d '' monitor &&
      IFS= read -r -d '' wallpaper &&
      IFS= read -r -d '' scaling; do
  size=$(jq -r --arg name "$monitor" '
    .[$name]
    | select(.current_mode != null and .logical != null)
    | .logical.transform as $transform
    | .modes[.current_mode]
    | if ($transform | test("(90|270)$"))
      then "0x0x\(.height)x\(.width)"
      else "0x0x\(.width)x\(.height)"
      end
  ' <<< "$outputs")

  if [ -n "$size" ]; then
    desktop_args+=(--screen-root "$monitor" --bg "$wallpaper" --scaling "$scaling")
    captures+=("$monitor" "$wallpaper" "$scaling" "$size")
  fi
done < <(jq -j --arg preset "$1" '
  .[$preset][]? | .monitor, "\u0000", .wallpaper, "\u0000", .scaling, "\u0000"
' "$WALLPAPER_PRESETS_FILE")

if (( ${#desktop_args[@]} == 0 )); then
  exit 0
fi

"$WALLPAPER_ENGINE_CLI" "${WALLPAPER_PLAYBACK_ARGS[@]}" "${desktop_args[@]}" >/dev/null

cache_dir="$WALLPAPER_BACKDROP_CACHE"
mkdir -p "$cache_dir"
generation=$(date +%s%N)

backdrop_status=0
for ((i = 0; i < ${#captures[@]}; i += 4)); do
  monitor=${captures[i]}
  wallpaper=${captures[i + 1]}
  scaling=${captures[i + 2]}
  size=${captures[i + 3]}
  output_path="$cache_dir/backdrop-$monitor-$generation.png"

  if ! "$WALLPAPER_ENGINE_CLI" "${WALLPAPER_PLAYBACK_ARGS[@]}" \
    --bg "$wallpaper" --scaling "$scaling" --window "$size" \
    --screenshot "$WALLPAPER_CAPTURE_DELAY_MS" --screenshot-output "$output_path" >/dev/null; then
    echo "Failed to capture Wallpaper Engine backdrop for $monitor" >&2
    backdrop_status=1
    continue
  fi

  updated=false
  for _ in $(seq 1 40); do
    if "$WALLPAPER_NOCTALIA" msg wallpaper-set "$monitor" "$output_path" >/dev/null 2>&1; then
      updated=true
      break
    fi
    sleep 0.25
  done

  if [ "$updated" != true ]; then
    echo "Failed to update Noctalia backdrop for $monitor" >&2
    backdrop_status=1
    continue
  fi

  find "$cache_dir" \
    -maxdepth 1 \
    -type f \
    -name "backdrop-$monitor-*.png" \
    ! -path "$output_path" \
    -delete
done
exit "$backdrop_status"
