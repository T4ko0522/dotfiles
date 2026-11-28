if ! jq -e --arg preset "${1:-}" 'has($preset)' "$WALLPAPER_PRESETS_FILE" >/dev/null; then
  echo "usage: wallpaper-preset <preset>" >&2
  echo "available presets: $WALLPAPER_AVAILABLE_PRESETS" >&2
  exit 2
fi

if [ -e "$WALLPAPER_ECO_MODE_FILE" ]; then
  exit 0
fi

exec "$WALLPAPER_RUN_WITH_ENGINE" "$WALLPAPER_APPLY" "$1"
