[ -d /sys/class/backlight ] &&
  [ "$(ls -A /sys/class/backlight 2>/dev/null)" ] &&
  ls /sys/class/power_supply 2>/dev/null | grep -q "^BAT" &&
  echo "|"
