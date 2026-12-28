umask 077

declaredSettings=$1
settingsPath=$2
settingsDirectory=${settingsPath:h}
statePath="$settingsDirectory/.nixcord-settings"

# 宣言が同じ世代では、アプリ内で変更された設定をそのまま使う。
if [[ -f "$settingsPath" && -f "$statePath" && "$(<$statePath)" = "$declaredSettings" ]]; then
  exit 0
fi

mkdir -p -- "$settingsDirectory"

temporarySettings=$(mktemp "$settingsDirectory/.settings.json.XXXXXXXX")
trap 'rm -f -- "$temporarySettings"' EXIT

if [[ -f "$settingsPath" ]]; then
  jq --slurp '.[0] * .[1]' "$settingsPath" "$declaredSettings" > "$temporarySettings"
else
  jq '.' "$declaredSettings" > "$temporarySettings"
fi

mv -fT -- "$temporarySettings" "$settingsPath"
print -r -- "$declaredSettings" > "$statePath"
