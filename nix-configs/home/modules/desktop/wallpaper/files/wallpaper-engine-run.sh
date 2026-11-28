# Keep clients tied to the managed daemon rather than letting them start their own.
exec "$WALLPAPER_SYSTEMD_RUN" --user --collect --pipe --wait --quiet --same-dir \
  --expand-environment=no --property="BindsTo=$WALLPAPER_ENGINE_UNIT" \
  --property="After=$WALLPAPER_ENGINE_UNIT" "$@"
