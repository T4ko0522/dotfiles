typeset -r target_dpi=1600 target_poll_rate=1000 retries=30

razer_call() {
  busctl --user --no-pager --json=short call org.razer "$@"
}

has_methods() {
  local methods=$1 method
  shift
  for method in "$@"; do
    [[ $methods == *$'\n'."$method"[[:blank:]]* ]] || return 1
  done
}

apply_settings() {
  local device=$1 methods=$2 name=$3
  local dpi_y=$target_dpi poll_rate=n/a dpi

  if has_methods "$methods" availableDPI; then
    dpi_y=0
  fi
  razer_call "$device" razer.device.dpi setDPI qq "$target_dpi" "$dpi_y" >/dev/null || return 1

  if has_methods "$methods" getPollRate setPollRate; then
    razer_call "$device" razer.device.misc setPollRate q "$target_poll_rate" >/dev/null || return 1
    poll_rate=$(razer_call "$device" razer.device.misc getPollRate | jq -er '.data[0]') || return 1
  fi

  dpi=$(razer_call "$device" razer.device.dpi getDPI |
    jq -er --argjson dpi_y "$dpi_y" '.data[0] | "(\(.[0]), \(if $dpi_y == 0 then 0 else .[1] end))"') || return 1
  printf 'razer-config: %s: dpi=%s poll_rate=%s\n' "$name" "$dpi" "$poll_rate"
}

for ((attempt = 0; attempt < retries; attempt++)); do
  serials=$(razer_call /org/razer razer.devices getDevices 2>/dev/null | jq -r '.data[0][]') || serials=
  found=false
  for serial in ${(f)serials}; do
    device="/org/razer/device/$serial"
    device_type=$(razer_call "$device" razer.device.misc getDeviceType 2>/dev/null | jq -er '.data[0]') || continue
    [[ $device_type == mouse ]] || continue

    # Skip devices misidentified as UNKNOWN_xxxx (openrazer#2487).
    name=$(razer_call "$device" razer.device.misc getDeviceName 2>/dev/null | jq -er '.data[0]') || continue
    [[ ${(U)name} != *UNKNOWN* ]] || continue
    methods=$(busctl --user --no-pager introspect org.razer "$device" 2>/dev/null) || continue
    has_methods "$methods" getDPI setDPI || continue

    found=true
    if ! apply_settings "$device" "$methods" "$name"; then
      printf 'razer-config: %s: failed to apply mouse settings\n' "$name" >&2
    fi
  done

  if [[ $found == true ]]; then
    exit 0
  fi
  sleep 1
done

printf 'razer-config: no correctly-identified mouse found\n' >&2
