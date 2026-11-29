audio_state="$XDG_STATE_HOME/serpantinum/audio.state"
serpantinum_settings="$XDG_CONFIG_HOME/serpantinum/settings.json"
serpantinum_font_stamp="$XDG_STATE_HOME/serpantinum/dotfiles-font"
serpantinum_wallpaper_theme_stamp="$XDG_STATE_HOME/serpantinum/dotfiles-wallpaper-theme"
serpantinum_sfx_stamp="$XDG_STATE_HOME/serpantinum/dotfiles-sfx-volume"

umask 077
mkdir -p -- "${audio_state:h}"

if [[ ! -e "$audio_state" ]]; then
  install -m 600 -- "$SERPANTINUM_AUDIO_DEFAULTS" "$audio_state"
fi

for layout in "$SERPANTINUM_WIDGET_LAYOUTS"/*(N); do
  widget_state="$XDG_STATE_HOME/serpantinum/widgets/${layout:t}/layout.json"
  if [[ ! -e "$widget_state" ]]; then
    install -D -m 600 -- "$layout" "$widget_state"
  fi
done

update_font=false
update_wallpaper_theme=false
update_sfx=false
sfx_volume=$(jq -er '.general.sfxVolume' "$SERPANTINUM_SETTINGS")
if [[ ! -r "$serpantinum_font_stamp" || "$(<"$serpantinum_font_stamp")" != "$SERPANTINUM_FONT" ]]; then
  update_font=true
fi
if [[ ! -e "$serpantinum_wallpaper_theme_stamp" ]]; then
  update_wallpaper_theme=true
fi
if [[ ! -r "$serpantinum_sfx_stamp" || "$(<"$serpantinum_sfx_stamp")" != "$sfx_volume" ]]; then
  update_sfx=true
fi

if [[ ! -e "$serpantinum_settings" ]]; then
  install -D -m 600 -- "$SERPANTINUM_SETTINGS" "$serpantinum_settings"
elif [[ "$update_font" == true || "$update_wallpaper_theme" == true || "$update_sfx" == true ]]; then
  temporary_serpantinum=$(mktemp "${serpantinum_settings:h}/.dotfiles-settings.XXXXXX")
  trap 'rm -f -- "$temporary_serpantinum"' EXIT
  jq -e --arg font "$SERPANTINUM_FONT" --argjson update_font "$update_font" \
    --argjson update_wallpaper_theme "$update_wallpaper_theme" \
    --argjson update_sfx "$update_sfx" --argjson sfx_volume "$sfx_volume" '
    (if $update_font then .theme.fontFamily = $font else . end)
    | if $update_wallpaper_theme then .theme.matugen = true else . end
    | if $update_sfx then .general.sfxVolume = $sfx_volume else . end
  ' \
    "$serpantinum_settings" > "$temporary_serpantinum"
  mv -fT -- "$temporary_serpantinum" "$serpantinum_settings"
fi
if [[ "$update_font" == true ]]; then
  printf '%s\n' "$SERPANTINUM_FONT" > "$serpantinum_font_stamp"
fi
if [[ "$update_wallpaper_theme" == true ]]; then
  touch -- "$serpantinum_wallpaper_theme_stamp"
fi
if [[ "$update_sfx" == true ]]; then
  printf '%s\n' "$sfx_volume" > "$serpantinum_sfx_stamp"
fi
