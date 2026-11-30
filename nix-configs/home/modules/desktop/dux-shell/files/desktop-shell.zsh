action=${1:-}
case "$action" in
  window-switcher)
    exec niri msg action focus-window-previous
    ;;
  control-center)
    exec dms ipc call control-center toggle
    ;;
  dash)
    shift
    exec dms ipc call dash toggle "$@"
    ;;
  ipc)
    shift
    exec dms ipc call "$@"
    ;;
  screenshot)
    shift
    exec dms screenshot "$@"
    ;;
  capture)
    case "${2:-}" in
      screenshot|menu|record|ocr) exec inir region "$2" ;;
      *) exit 2 ;;
    esac
    ;;
  notifications)
    exec dms ipc call notifications toggle
    ;;
  audio)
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
        output=$(niri msg --json focused-output | jq -er '.name')
        exec serpantinum-desktop-widgets ipc call widget-redactor open "$output" ""
        ;;
      *) exit 2 ;;
    esac
    ;;
  wallpaper)
    export WALLPAPER_WORKSHOP_OUTPUT
    WALLPAPER_WORKSHOP_OUTPUT=$(niri msg --json focused-output | jq -er '.name | strings | select(length > 0)')
    exec serpantinum-wallpaper-picker
    ;;
  *)
    print -u2 -- 'Usage: desktop-shell {window-switcher|control-center|dash|ipc|screenshot|capture|notifications|audio|calendar|widgets|wallpaper}'
    exit 2
    ;;
esac
