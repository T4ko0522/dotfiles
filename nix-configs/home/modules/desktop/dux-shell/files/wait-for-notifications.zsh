unit=$1
for attempt in {1..120}; do
  if busctl --user status org.freedesktop.Notifications 2>/dev/null |
    grep -Fxq "UserUnit=$unit"; then
    exit 0
  fi
  sleep 0.2
done

print -u2 -- "$unit did not take ownership of org.freedesktop.Notifications"
exit 1
