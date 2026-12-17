if (( ! $# )) || [[ $1 != /* || ! -x $1 || -d $1 ]]; then
  print -u2 'Usage: codex-sudo /absolute/path/to/command [args...]'
  exit 2
fi

umask 077
work=$(mktemp -d "${XDG_RUNTIME_DIR:?}/codex-sudo.XXXXXXXX")
function cleanup {
  if [[ -n ${terminal_pid:-} && ! -s $work/result ]]; then
    kill -TERM "$terminal_pid" 2>/dev/null || true
  fi
  rm -rf -- "$work"
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

ghostty \
  --config-default-files=false \
  --config-file="$CODEX_SUDO_GHOSTTY_CONFIG" \
  --class="$CODEX_SUDO_APP_ID" \
  --title="Codex sudo" \
  --working-directory="$PWD" \
  -e "$CODEX_SUDO_RUNNER" "$work" "$@" >"$work/ghostty.log" 2>&1 &
terminal_pid=$!
while [[ ! -s $work/result ]]; do
  if ! kill -0 "$terminal_pid" 2>/dev/null; then
    [[ -s $work/result ]] && break
    tail -n 5 "$work/ghostty.log" >&2 || true
    print -u2 'Ghostty が終了したため、実行結果を確認できません。'
    exit 1
  fi
  sleep 0.2
done
cat "$work/output"
exit "$(<"$work/result")"
