count=$(busctl --user get-property org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems 2>/dev/null | sed -n "s/^as \\([0-9]\\+\\).*/\\1/p")
if [ "${count:-0}" -gt 0 ]; then
  echo '{"text":"|","class":"show"}'
else
  echo '{"text":"","class":"hide"}'
fi
