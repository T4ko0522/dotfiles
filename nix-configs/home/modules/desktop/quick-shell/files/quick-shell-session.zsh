if ! tmux has-session -t "$QUICK_SHELL_SESSION" 2>/dev/null; then
  tmux new-session -d -s "$QUICK_SHELL_SESSION" \
    env QUICK_SHELL=1 STARSHIP_CONFIG="$QUICK_SHELL_STARSHIP_CONFIG" zsh -l
fi

tmux set-option -t "$QUICK_SHELL_SESSION" status off
exec tmux attach-session -t "$QUICK_SHELL_SESSION"
