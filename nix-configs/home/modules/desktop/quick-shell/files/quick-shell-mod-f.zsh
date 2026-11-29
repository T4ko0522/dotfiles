if niri msg -j windows \
  | jq -e --arg app_id "$QUICK_SHELL_APP_ID" 'any(.[]; .is_focused and .app_id == $app_id)' >/dev/null; then
  tmux send-keys -t "$QUICK_SHELL_SESSION" \
    "$QUICK_SHELL_WEZTERM" Enter
else
  niri msg action maximize-column
fi
