typeset -A services=(
  dux dux-shell.service
  serpantinum serpantinum.service
  original classic-desktop.target
)

current_shell() {
  local shell
  for shell in dux serpantinum original; do
    if systemctl --user is-active --quiet "$services[$shell]"; then
      print -r -- "$shell"
      return
    fi
  done
  print -r -- none
}

switch_shell() {
  local target=$1
  local current
  : "${XDG_RUNTIME_DIR:?A running graphical session is required}"
  exec {lock_fd}>"$XDG_RUNTIME_DIR/desktop-shell.lock"
  flock -w 95 "$lock_fd"
  current=$(current_shell)
  [[ "$target" != "$current" ]] || return 0
  if [[ "$current" != none ]]; then
    systemctl --user stop "$services[$current]"
  fi
  if ! systemctl --user start "$services[$target]"; then
    systemctl --user stop "$services[$target]" || true
    if [[ "$current" != none ]]; then
      systemctl --user start "$services[$current]"
    fi
    return 1
  fi
}

capture() {
  local treatment=$1
  local geometry
  case "$treatment" in
    screenshot|menu|record|ocr) ;;
    *) return 2 ;;
  esac
  case "$(current_shell)" in
    dux)
      systemctl --user is-active --quiet inir-capture.service
      exec inir region "$treatment"
      ;;
    original)
      systemctl --user is-active --quiet inir.service
      exec inir region "$treatment"
      ;;
    serpantinum)
      case "$treatment" in
        record)
          if [[ -s "$HOME/.cache/serpantinum/recording/rec_pid" ]]; then
            exec serpantinum screenshot --record --backend wf-recorder
          fi
          geometry=$(slurp) || return 0
          exec serpantinum screenshot --record --backend wf-recorder --geometry "$geometry"
          ;;
        ocr)
          geometry=$(slurp) || return 0
          exec serpantinum screenshot --ocr --geometry "$geometry"
          ;;
        *) exec serpantinum screenshot ;;
      esac
      ;;
    *) return 1 ;;
  esac
}

action=${1:-status}
case "$action" in
  dux|serpantinum|original)
    switch_shell "$action"
    ;;
  status)
    current_shell
    ;;
  window-switcher)
    if [[ "$(current_shell)" == original ]]; then
      exec noctalia msg window-switcher
    fi
    exec niri msg action focus-window-previous
    ;;
  control-center)
    case "$(current_shell)" in
      dux) exec dms ipc call control-center toggle ;;
      serpantinum) exec serpantinum msg toggle system ;;
      original) exec noctalia msg panel-toggle control-center ;;
    esac
    exit 1
    ;;
  dash)
    shift
    [[ "$(current_shell)" == dux ]] || exit 1
    exec dms ipc call dash toggle "$@"
    ;;
  ipc|screenshot)
    shift
    [[ "$(current_shell)" == dux ]] || exit 1
    if [[ "$action" == ipc ]]; then
      exec dms ipc call "$@"
    fi
    exec dms screenshot "$@"
    ;;
  capture)
    capture "${2:-}"
    ;;
  notifications)
    case "$(current_shell)" in
      dux) exec dms ipc call notifications toggle ;;
      serpantinum) exec serpantinum msg toggle notifications ;;
      original)
        systemctl --user is-active --quiet inir.service
        exec inir sidebarRight toggle
        ;;
    esac
    exit 1
    ;;
  audio)
    [[ "$(current_shell)" == dux ]] || exit 1
    systemctl --user start serpantinum-volume-panel.service
    for attempt in {1..30}; do
      result=$(qs -p "$DESKTOP_VOLUME_PANEL" ipc call serpantinum-volume status 2>/dev/null) || result=
      if [[ "$result" == true || "$result" == false ]]; then
        exec qs -p "$DESKTOP_VOLUME_PANEL" ipc call serpantinum-volume toggle
      fi
      sleep 0.1
    done
    exit 1
    ;;
  calendar)
    exec dcal toggle
    ;;
  widgets)
    case "${2:-dux}" in
      dux) exec dms ipc call desktopWidget edit ;;
      inir) exec inir background toggleEditMode ;;
      serpantinum)
        if [[ "$(current_shell)" == serpantinum ]]; then
          exec serpantinum msg toggle redactor
        fi
        output=$(niri msg --json focused-output | jq -er '.name')
        exec serpantinum-desktop-widgets ipc call widget-redactor open "$output" ""
        ;;
      *) exit 2 ;;
    esac
    ;;
  wallpaper)
    exec serpantinum-wallpaper-picker
    ;;
  *)
    print -u2 -- 'Usage: desktop-shell {status|dux|serpantinum|original|window-switcher|control-center|dash|ipc|screenshot|capture|notifications|audio|calendar|widgets|wallpaper}'
    exit 2
    ;;
esac
