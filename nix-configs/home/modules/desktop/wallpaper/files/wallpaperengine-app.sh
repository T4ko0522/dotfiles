if [[ "${1:-}" == --check-config ]]; then
  exec "$WALLPAPER_ENGINE_CLI" "$@"
fi
if [[ "$#" -eq 1 ]]; then
  case "$1" in
    --help|-h) exec "$WALLPAPER_ENGINE_CLI" "$1" ;;
    --daemon) exec "$WALLPAPER_SYSTEMCTL" --user start "$WALLPAPER_ENGINE_UNIT" ;;
  esac
fi
exec "$WALLPAPER_RUN_WITH_ENGINE" "$WALLPAPER_ENGINE_CLI" "$@"
