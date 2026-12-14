umask 077
directory=${WALLPAPER_ENGINE_SETTINGS:h}
mkdir -p -- "$directory"
[[ -d "$directory" && ! -L "$directory" && -O "$directory" ]] || exit 1
cd -- "$directory"
[[ $(stat -c %a .) == 700 ]] || exit 1

# Share the engine's permanent lock across the read, merge and atomic replacement.
for file in settings.lock settings.json; do
  [[ ! -L "$file" ]] || exit 1
  if [[ -e "$file" ]]; then
    [[ -f "$file" && -O "$file" && $(stat -c '%a:%h' "$file") == 600:1 ]] || exit 1
  fi
done
exec 9>>settings.lock
flock 9

pending=$(mktemp .settings.XXXXXXXX)
trap 'rm -f -- "$pending"' EXIT
sourceFile=/dev/null
[[ ! -e settings.json ]] || sourceFile=settings.json
jq -ces --arg source "$sourceFile" --slurpfile config "$WALLPAPER_CONFIG" '
  (if $source == "/dev/null" then
    {version:"v2", saved:{generation:0, general:{}, assignments:{}, intents:{}, saved_requests:{}},
     next_request:0, requests:{}}
  elif length == 1 then .[0]
  else error("Expected one settings document")
  end)
  | if .version != "v2" or (.saved.assignments | type) != "object"
      or (.saved.general | type) != "object" or (.saved.generation | type) != "number"
    then error("Invalid linux-wallpaperengine settings") else . end
  | .saved as $before
  | .saved.general += $config[0].general
  | .saved.assignments[].wallpaper.playback += $config[0].playback
  | if .saved == $before then halt else .saved.generation += 1 end
' "$sourceFile" > "$pending"
if [[ -s "$pending" ]]; then
  mv -fT -- "$pending" settings.json
fi
