if (( $# )); then
  print -u2 'Usage: codex-keyveil-switch'
  exit 2
fi

exec "$KEYVEIL_NH" os switch
