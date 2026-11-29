palette_file=$WALLPAPER_THEME_PALETTE
dux_cache=${1:-$WALLPAPER_THEME_DUX_CACHE}
state_dir=$WALLPAPER_THEME_STATE
serpantinum_preview_state=${2:-}

colors=$(jq -ce '
  def scheme($mode):
    map_values(.[$mode].color)
    | if all(.[]; type == "string" and test("^#[0-9a-fA-F]{6}$"))
      then . else error("Invalid wallpaper palette color") end;
  .colors | {dark: scheme("dark"), light: scheme("light")}
  | if all(.[]; has("primary") and has("background") and has("on_surface"))
    then . else error("Incomplete wallpaper palette") end
' "$palette_file")

dux=$(jq -c '{colors: .}' <<< "$colors")
inir=$(jq -c '.dark + {darkmode: true}' <<< "$colors")
serpantinum=$(jq -ce '
  .dark as $colors
  | {
    base: $colors.surface_container_lowest,
    mantle: $colors.surface_container_low,
    crust: $colors.surface,
    text: $colors.on_surface,
    subtext0: $colors.on_surface_variant,
    subtext1: $colors.outline,
    surface0: $colors.surface_container,
    surface1: $colors.surface_container_high,
    surface2: $colors.surface_container_highest,
    overlay0: $colors.inverse_surface,
    overlay1: $colors.inverse_surface,
    overlay2: $colors.inverse_surface,
    blue: $colors.primary,
    sapphire: $colors.primary_container,
    peach: $colors.tertiary,
    green: $colors.secondary,
    red: $colors.error,
    mauve: $colors.primary,
    pink: $colors.tertiary_container,
    yellow: $colors.secondary_container,
    maroon: $colors.error_container,
    teal: $colors.secondary
  }
  | if all(.[]; type == "string") then . else error("Incomplete Serpantinum palette") end
' <<< "$colors")

write_colors() {
  local target=$1 contents=$2 staging
  mkdir -p -- "${target:h}"
  staging=$(mktemp "${target:h}/.wallpaper-colors.XXXXXX")
  {
    printf '%s\n' "$contents" > "$staging"
    if ! cmp -s -- "$staging" "$target"; then
      mv -fT -- "$staging" "$target"
    fi
  } always {
    rm -f -- "$staging"
  }
}

umask 077
write_colors "$dux_cache/dms/dms-colors.json" "$dux"
write_colors "$state_dir/quickshell/user/generated/colors.json" "$inir"
write_colors "$state_dir/serpantinum/qs_matugen_colors.json" "$serpantinum"
if [[ -n "$serpantinum_preview_state" ]]; then
  write_colors "$serpantinum_preview_state/qs_matugen_colors.json" "$serpantinum"
fi
