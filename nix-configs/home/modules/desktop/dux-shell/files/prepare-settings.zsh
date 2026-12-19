settings_dir="$DMS_CONFIG_HOME/dms"
seed_stamp="$DMS_STATE_HOME/dms/dotfiles-settings"
lockscreen_stamp="$DMS_STATE_HOME/dms/dotfiles-lockscreen"

umask 077
mkdir -p -- "$settings_dir" "${seed_stamp:h}"
temporary=$(mktemp -d "$settings_dir/.dotfiles-settings.XXXXXX")
temporary_session=
trap 'rm -rf -- "$temporary"; [[ -z "$temporary_session" ]] || rm -f -- "$temporary_session"' EXIT

# Dux writes these files atomically, so its live settings need writable files.
# Apply a new snapshot once and keep later edits made through the settings UI.
if [[ ! -r "$seed_stamp" || "$(<"$seed_stamp")" != "$DMS_SETTINGS" ]]; then
  existing="$settings_dir/settings.json"
  if [[ ! -e "$existing" ]]; then
    existing=/dev/null
  fi
  jq -e -s '
    if any(.[]; type != "object") then error("Expected Dux settings objects")
    else
      (.[0].desktopWidgetInstances // null) as $widgets
      | reduce .[] as $settings ({}; . * $settings)
      | if ($widgets | type) == "array" then .desktopWidgetInstances = $widgets else . end
    end
  ' "$existing" "$DMS_SETTINGS" > "$temporary/settings"
  mv -fT -- "$temporary/settings" "$settings_dir/settings.json"
  printf '%s\n' "$DMS_SETTINGS" > "$seed_stamp"
fi

session="$DMS_STATE_HOME/dms/session.json"
if [[ ! -e "$session" || ! -r "$lockscreen_stamp" || "$(<"$lockscreen_stamp")" != "$DMS_LOCKSCREEN" ]]; then
  existing_session="$session"
  if [[ ! -e "$session" ]]; then
    existing_session=/dev/null
  fi
  temporary_session=$(mktemp "${session:h}/.dotfiles-session.XXXXXX")
  jq -e -s '
    .[0].session as $lockscreen
    | (.[1] // {configVersion: $lockscreen.configVersion})
    | .desktopWidgetInstancePositions = ((.desktopWidgetInstancePositions // {}) + $lockscreen.desktopWidgetInstancePositions)
  ' "$DMS_LOCKSCREEN" "$existing_session" > "$temporary_session"
  mv -fT -- "$temporary_session" "$session"
  temporary_session=
  printf '%s\n' "$DMS_LOCKSCREEN" > "$lockscreen_stamp"
fi

if [[ $DMS_MONITORED_GPUS != '[]' ]] &&
  ! jq -e --argjson gpus "$DMS_MONITORED_GPUS" '($gpus - (.enabledGpuPciIds // [])) == []' "$session" >/dev/null; then
  temporary_session=$(mktemp "${session:h}/.dotfiles-session.XXXXXX")
  jq -e --argjson gpus "$DMS_MONITORED_GPUS" '
    .enabledGpuPciIds |= ((. // []) as $ids | $ids + ($gpus - $ids))
  ' "$session" > "$temporary_session"
  mv -fT -- "$temporary_session" "$session"
  temporary_session=
fi

plugins="$settings_dir/plugin_settings.json"
if [[ ! -e "$plugins" ]]; then
  printf '%s\n' '{}' > "$temporary/empty"
  plugins="$temporary/empty"
fi
if ! jq -e 'type == "object" and has("codexUsage") and has("equalizer")' "$plugins" >/dev/null; then
  jq -e '{codexUsage: {enabled: true}, equalizer: {enabled: true}} + .' "$plugins" > "$temporary/plugins"
  mv -fT -- "$temporary/plugins" "$settings_dir/plugin_settings.json"
fi
