config_file="$HOME/.config/inir-session/illogical-impulse/config.json"
mkdir -p -- "${config_file:h}"
umask 077
temp_file=$(mktemp "${config_file:h}/config.XXXXXX")
trap 'rm -f -- "$temp_file"' EXIT

existing_config=/dev/null
if [[ -e "$config_file" ]]; then
  existing_config="$config_file"
fi

jq -e -s '
  def allow_widget_placement:
    (.screenList // [] | unique) as $outputs
    | if ($outputs | length) == 0 then .
      else
        [paths(objects | .enable? == true) as $path
          | select(($path | length == 1) and (getpath($path) | has("placementStrategy"))
              or ($path | length == 2 and .[0] == "custom"))
          | $path] as $enabled
        | reduce $outputs[] as $output (.;
            .outputOverrides |= (
              (. // [])
              | if any(.[]; .output == $output) then . else . + [{output: $output, widgets: {}}] end
              | map(if .output == $output then
                  reduce $enabled[] as $path (.;
                    .widgets[($path | join("."))] |=
                      (if has("enable") then . else .enable = true end))
                else . end)))
        | reduce $enabled[] as $path (.; setpath($path + ["enable"]; false))
        | .screenList = []
      end;

  if any(.[]; type != "object") then
    error("Expected iNiR settings objects")
  else
    (if length > 1 then .[0] else {} end) as $existing
    | ($existing.background.widgets // {}) as $widgets
    | reduce .[] as $settings ({}; . * $settings)
    | .background.widgets *= $widgets
    | .background.widgets |= allow_widget_placement
  end
' "$existing_config" "$INIR_SETTINGS" > "$temp_file"

if ! cmp -s -- "$temp_file" "$config_file"; then
  mv -fT -- "$temp_file" "$config_file"
fi
