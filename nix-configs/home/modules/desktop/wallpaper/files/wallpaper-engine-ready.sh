# The daemon binds a staging socket before publishing control.sock.
while true; do
  while read -r _ state _ _ socket _ _ _ owner; do
    if [[ "$state" == LISTEN && "$owner" == *"pid=$MAINPID,"* &&
          "$socket" == "$XDG_RUNTIME_DIR"/we-*/* &&
          -S "${socket%/*}/control.sock" ]]; then
      exit 0
    fi
  done < <(ss -H -xlpn)
  sleep 0.1
done
