read_targets() {
  if [[ ! -f "$WALLPAPER_ENGINE_STATE" ]]; then
    jq -c 'map_values(null)' <<< "$sizes"
    return
  fi
  # Temporary preset scaling is only available on the displayed assignment.
  local displayed='{}'
  if [[ "$WALLPAPER_PRESET_SCALING_OUTPUTS" != '[]' ]]; then
    displayed=$("$WALLPAPER_ENGINE_CLI" --resync | jq -ce --argjson outputs "$WALLPAPER_PRESET_SCALING_OUTPUTS" '
      .result.snapshot.outputs | map(.output_id as $id
        | select(.displayed != null and ($outputs | index($id) != null))
        | {key: $id, value: (.displayed.wallpaper | {source, scaling: .presentation.scaling})})
      | from_entries
    ') || return 1
  fi
  jq -c --argjson sizes "$sizes" --argjson displayed "$displayed" --slurpfile config "$WALLPAPER_ENGINE_CONFIG" '
    def property_value:
      if .kind == "color" then
        .rgba | map(tostring) | join(" ")
        | if contains(".") then . else sub("^(?<n>-?[0-9]+)"; "\(.n).0") end
      else .value | tostring end;

    ($sizes | map_values(null)) + (.saved.assignments | to_entries
    | map(
        .key as $monitor | $sizes[$monitor] as $size
        | select($size != null and .value.ownership.kind == "independent")
        | .value.wallpaper as $wallpaper
        | $wallpaper.source as $source
        | select($source.kind == "path" or $source.kind == "workshop")
        | ($config[0].outputs[$monitor] // {}) as $output
        | ($config[0].playback + ($output.playback // {})) as $playback
        | $displayed[$monitor] as $live
        | .value = (
            ["--bg", ($source.path // ($source.id | tostring)),
             "--window", $size,
             "--scaling", (if $live.source == $source then $live.scaling
               else $output.scaling // $config[0].presentation.scaling // "default" end),
             "--clamp", ($output.clamp // $config[0].presentation.clamp // "clamp"),
             "--fps", ($playback.fps | tostring),
             "--hwdec", "no",
             "--video-decode-size", $playback.video_decode_size,
             "--web-render-scale", ($playback.web_render_scale | tostring),
             "--silent"]
            + (if $wallpaper.assets_override then ["--assets-dir", $wallpaper.assets_override] else [] end)
            + (if $playback.audio_processing then [] else ["--no-audio-processing"] end)
            + [("mouse", "parallax", "particles") as $feature
               | select($playback["\($feature)_enabled"] | not) | "--disable-\($feature)"]
            + (if $playback.mouse_trails_enabled then [] else ["--disable-mouse-trails"] end)
            + (if $playback.dump_structure then ["--dump-structure"] else [] end)
            + [$playback.render_debug[] | "--render-debug",
                ((.kind | gsub("_"; "-")) + (if has("id") then "=\(.id)" else "" end))]
            + [$wallpaper.properties[] | "--property", (.name + "=" + (.value | property_value))]
            + [$wallpaper.raw_properties[] | "--property", (.name + "=" + .value)]
          )
      ) | from_entries)
  ' "$WALLPAPER_ENGINE_STATE"
}

capture() (
  image=$1
  shift
  runtime=$XDG_RUNTIME_DIR
  private=$(mktemp -d "$runtime/we-cap.XXXXXX") || exit 1
  daemon=
  trap '
    if [[ -n "$daemon" ]]; then
      kill -TERM "$daemon" 2>/dev/null || true
      for ((i = 0; i < 50; i++)); do
        kill -0 "$daemon" 2>/dev/null || break
        sleep 0.1
      done
      if ((i == 50)); then
        kill -KILL "$daemon" 2>/dev/null || true
      fi
      wait "$daemon" 2>/dev/null || true
    fi
    rm -r -- "$private"
  ' EXIT
  trap 'exit 143' TERM
  trap 'exit 130' INT
  display=$WAYLAND_DISPLAY
  if [[ "$display" != /* ]]; then
    display="$runtime/$display"
  fi
  capture_env=(
    "XDG_RUNTIME_DIR=$private"
    "XDG_CONFIG_HOME=$private/config"
    "XDG_STATE_HOME=$private/state"
    "WAYLAND_DISPLAY=$display"
    "PULSE_SERVER=${PULSE_SERVER-unix:$runtime/pulse/native}"
  )

  # Keep capture crashes isolated from the daemon playing the desktop wallpaper.
  # Start the delay at renderer readiness so scene loading cannot consume it.
  env -u LWE_SCREENSHOT_DELAY_FROM_DAEMON_START "${capture_env[@]}" "$WALLPAPER_ENGINE_CLI" --daemon &
  daemon=$!
  setopt NULL_GLOB
  for ((i = 0; i < 100; i++)); do
    sockets=("$private"/we-*/control.sock)
    if kill -0 "$daemon" 2>/dev/null && [[ -S "${sockets[1]:-}" ]]; then
      timeout --kill-after=5s "$((delay / 1000 + 30))s" \
        env "${capture_env[@]}" "$WALLPAPER_ENGINE_CLI" "$@" \
        --screenshot "$delay" --screenshot-output "$image" >/dev/null
      exit $?
    fi
    kill -0 "$daemon" 2>/dev/null || break
    sleep 0.05
  done
  echo "Capture daemon did not start" >&2
  exit 1
)

still_current() {
  local targets latest
  targets=$(read_targets) || return 1
  latest=$(jq -c --arg monitor "$1" '.[$monitor]' <<< "$targets") || return 1
  [[ "$latest" == "$2" ]] || return 2
}

refresh() {
  local monitor=$1 args=$2 fingerprint image
  local -a flags
  local flag
  still_current "$monitor" "$args" || return "$?"
  fingerprint=$(printf 'renderer-ready\n%s\n%s' "$delay" "$args" | sha256sum) || return 1
  image="$cache/backdrop-$monitor-${fingerprint%% *}.png"

  if [[ ! -s "$image" ]]; then
    flags=()
    while IFS= read -r -d '' flag; do
      flags+=("$flag")
    done < <(jq -j '.[] | ., "\u0000"' <<< "$args")
    local pending
    pending=$(mktemp --suffix=.png "$cache/capture.XXXXXX") || return 1
    if ! capture "$pending" "${flags[@]}" || [[ ! -s "$pending" ]] || ! mv -f -- "$pending" "$image"; then
      rm -f -- "$pending"
      return 1
    fi
  fi
  still_current "$monitor" "$args" || return "$?"
  touch -m -- "$image" || return 1
  images[$monitor]=$image
}

delay=$WALLPAPER_CAPTURE_DELAY_MS
cache=$WALLPAPER_BACKDROP_CACHE
exec 9>"$XDG_RUNTIME_DIR/wallpaper-backdrop.lock"
flock 9
exec 8>"$XDG_RUNTIME_DIR/wallpaper-preset.lock"
outputs=$(niri msg --json outputs)
sizes=$(jq -c '
  with_entries(
    .key as $monitor
    | select(($ARGS.positional | length == 0 or index($monitor) != null)
             and .value.current_mode != null and .value.logical != null)
    | .value |= (
        .logical.transform as $transform | .modes[.current_mode]
        | if ($transform | tostring | test("(90|270)$"))
          then "0x0x\(.height)x\(.width)" else "0x0x\(.width)x\(.height)" end
      )
  )
' --args "$@" <<< "$outputs")
mkdir -p "$cache"

typeset -A attempted=() failures=() images=()
targets=$(read_targets)
while true; do
  changed=false
  while IFS= read -r -d '' monitor && IFS= read -r -d '' args; do
    [[ "${attempted[$monitor]:-}" != "$args" ]] || continue
    attempted[$monitor]=$args
    unset "failures[$monitor]" "images[$monitor]"
    [[ "$args" != null ]] || continue
    if refresh "$monitor" "$args"; then
      continue
    else
      refresh_status=$?
    fi
    if ((refresh_status == 2)); then
      unset "attempted[$monitor]"
      changed=true
    else
      echo "Failed to refresh Overview background for $monitor" >&2
      failures[$monitor]=1
    fi
  done < <(jq -j 'to_entries[] | .key, "\u0000", (.value | tojson), "\u0000"' <<< "$targets")
  # A capture can take tens of seconds. Synchronize with wallpaper changes only
  # when validating and publishing the completed images.
  flock 8
  latest=$(read_targets)
  if [[ "$changed" == false && "$latest" == "$targets" ]]; then
    manifest=$(mktemp "$cache/outputs.XXXXXX")
    for monitor in "${(@k)images}"; do
      printf '%s\0%s\0' "$monitor" "$images[$monitor]"
    done | jq -Rs 'split("\u0000") | . as $pairs |
      [range(0; length; 2) | select($pairs[. + 1] != null) |
        {key: $pairs[.], value: $pairs[. + 1]}] | from_entries' > "$manifest"
    mv -f -- "$manifest" "$cache/outputs.json"
    flock -u 8
    for monitor in "${(@k)images}"; do
      kept=0
      for previous in "$cache/backdrop-$monitor-"*.png(N.om); do
        [[ "$previous" != "$images[$monitor]" && "${previous%-*}" == "$cache/backdrop-$monitor" ]] || continue
        if (( kept < 3 )); then
          kept=$((kept + 1))
        else
          rm -f -- "$previous"
        fi
      done
    done
    (("${#failures[@]}" == 0))
    exit $?
  fi
  flock -u 8
  targets=$latest
done
