case "${1:-}" in
  off)
    mode=Off
    color=000000
    ;;
  on)
    mode=Static
    color=$CASE_LIGHTING_COLOR
    ;;
  *)
    printf 'usage: galleria-case-lighting {on|off}\n' >&2
    exit 2
    ;;
esac

for _ in {1..10}; do
  devices="$(openrgb --client 127.0.0.1:6742 --list-devices 2>/dev/null || true)"
  if [[ "$devices" == *"$CASE_LIGHTING_DEVICE"* ]] && \
    openrgb \
      --client 127.0.0.1:6742 \
      --device "$CASE_LIGHTING_DEVICE" \
      --zone 1 \
      --size "$CASE_LIGHTING_ZONE_SIZE" \
      --mode "$mode" \
      --color "$color" \
      --device "$CASE_LIGHTING_DEVICE" \
      --zone 2 \
      --size "$CASE_LIGHTING_ZONE_SIZE" \
      --mode "$mode" \
      --color "$color"; then
    exit 0
  fi
  sleep 1
done

printf 'OpenRGB device did not become ready: %s\n' "$CASE_LIGHTING_DEVICE" >&2
exit 1
