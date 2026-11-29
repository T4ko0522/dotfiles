if [ -z "${TMUX:-}" ]; then
  echo "quick-shell-wezterm: Quick Shell の中で実行してください" >&2
  exit 1
fi

current_session="$(tmux display-message -p '#S')"
if [ "$current_session" != "$QUICK_SHELL_SESSION" ]; then
  echo "quick-shell-wezterm: Quick Shell の中で実行してください" >&2
  exit 1
fi

tmux_socket="${TMUX%%,*}"
current_client="$(tmux display-message -p '#{client_tty}')"
wezterm_pid=""

if ! wezterm cli spawn -- \
  tmux -S "$tmux_socket" attach-session -t "$QUICK_SHELL_SESSION" >/dev/null 2>&1; then
  wezterm start --always-new-process -- \
    tmux -S "$tmux_socket" attach-session -t "$QUICK_SHELL_SESSION" &
  wezterm_pid=$!
fi

for _ in $(seq 1 50); do
  client_count="$(tmux -S "$tmux_socket" list-clients -t "$QUICK_SHELL_SESSION" -F '#{client_tty}' | wc -l)"
  if [ "$client_count" -gt 1 ]; then
    exec tmux detach-client -t "$current_client"
  fi
  if [ -n "$wezterm_pid" ] && ! kill -0 "$wezterm_pid" 2>/dev/null; then
    wait "$wezterm_pid"
    echo "quick-shell-wezterm: WezTerm を起動できませんでした" >&2
    exit 1
  fi
  sleep 0.1
done

echo "quick-shell-wezterm: WezTerm の接続を確認できませんでした" >&2
exit 1
