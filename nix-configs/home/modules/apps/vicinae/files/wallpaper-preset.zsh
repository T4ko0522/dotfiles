# @vicinae.schemaVersion 1
# @vicinae.title Wallpaper: @presetTitle@
# @vicinae.mode compact
# @vicinae.icon 🖼️
# @vicinae.keywords ["wallpaper", "preset", "background"]

set -eu

@presetCommand@ @presetName@ >/dev/null
printf 'Applied wallpaper preset: %s\n' @presetName@
