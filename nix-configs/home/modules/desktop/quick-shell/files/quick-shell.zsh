app_id="$QUICK_SHELL_APP_ID"
windows_json="$(niri msg -j windows 2>/dev/null || true)"
window_id="$(
  printf '%s' "$windows_json" \
    | jq -r --arg app_id "$app_id" '
        [.[] | select(.app_id == $app_id)]
        | sort_by(.focus_timestamp.secs // 0, .focus_timestamp.nanos // 0)
        | last
        | .id // empty
      '
)"

if [ -n "$window_id" ]; then
  is_focused="$(
    printf '%s' "$windows_json" \
      | jq -r --argjson id "$window_id" '.[] | select(.id == $id) | .is_focused'
  )"

  if [ "$is_focused" = "true" ]; then
    niri msg action close-window --id "$window_id"
  else
    niri msg action focus-window --id "$window_id"
  fi

  exit 0
fi

exec ghostty \
  --config-default-files=false \
  --config-file="$QUICK_SHELL_GHOSTTY_CONFIG" \
  --class="$app_id" \
  --title="Quick Shell" \
  -e "$QUICK_SHELL_SESSION_COMMAND"
