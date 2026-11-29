if pgrep -u "$USER" -x nwg-bar >/dev/null; then
  pkill -u "$USER" -x nwg-bar
  exit 0
fi

exec nwg-bar -p top -f -a middle -mt 34 -i 34 -t power-menu.json -s power-menu.css
