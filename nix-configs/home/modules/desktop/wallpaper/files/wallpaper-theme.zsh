[[ -r "$WALLPAPER_ENGINE_SETTINGS" ]] || exit 0

outputs=$(niri msg --json outputs)
wallpaper=$(jq -c --arg preferred "$WALLPAPER_THEME_OUTPUT" --argjson outputs "$outputs" '
  (.saved.assignments // {}) | to_entries
  | map(select($outputs[.key].current_mode != null and $outputs[.key].logical != null))
  | (map(select(.key == $preferred))[0] // .[0]) // empty
  | {output: .key, id: (.value.wallpaper.source
      | if .kind == "workshop" then .id | tostring
        elif .kind == "path" then .path | sub("/+$"; "") | split("/") | last
        else "" end)}
' "$WALLPAPER_ENGINE_SETTINGS")
[[ -n "$wallpaper" ]] || exit 0

palette=$WALLPAPER_THEME_PALETTE
umask 077
mkdir -p -- "${palette:h}"
pending=$(mktemp "${palette:h}/.wallpaper-theme.XXXXXX")
trap 'rm -f -- "$pending"' EXIT

jq -ce --slurpfile groups "$WALLPAPER_THEME_GROUPS" --argjson wallpaper "$wallpaper" '
  ($groups[0][$wallpaper.id] // "neutral") as $group
  | .[$group] | .wallpaper_engine = {group: $group, output: $wallpaper.output}
' "$WALLPAPER_THEME_PALETTES" > "$pending"
if ! cmp -s -- "$pending" "$palette"; then
  mv -fT -- "$pending" "$palette"
fi
