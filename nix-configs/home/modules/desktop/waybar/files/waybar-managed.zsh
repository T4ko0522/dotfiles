config_file=$WAYBAR_CONFIG
if [ -e "$WAYBAR_ECO_MODE_FILE" ]; then
  config_file=$WAYBAR_ECO_CONFIG
fi

exec waybar --config "$config_file"
