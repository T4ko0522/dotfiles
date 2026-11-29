log() {
  printf '%s\n' "$*" | "$SYSTEMD_CAT" -t niri-session-diagnostic -p info
}

on_exit() {
  local exit_status=$?
  trap - EXIT
  log "exited pid=$$ ppid=$PPID session=${XDG_SESSION_ID:-unset} status=$exit_status"
  exit "$exit_status"
}

on_signal() {
  local signal=$1 exit_status=$2
  log "received signal=$signal pid=$$ ppid=$PPID session=${XDG_SESSION_ID:-unset}"
  exit "$exit_status"
}

trap on_exit EXIT
trap 'on_signal HUP 129' HUP
trap 'on_signal INT 130' INT
trap 'on_signal TERM 143' TERM

log "started pid=$$ ppid=$PPID session=${XDG_SESSION_ID:-unset} args=$*"
"$NIRI_SESSION" "$@"
