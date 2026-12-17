if [[ ! -t 0 || ! -t 1 || ! -t 2 || -n ${CI:-} || -n ${GH_PROMPT_DISABLED:-} ||
      -n ${GH_TOKEN:-} || -n ${GITHUB_TOKEN:-} || ${GH_HOST:-github.com} != github.com ||
      ${1:-} == (auth|alias|extension|completion|help) ]]; then
  exec "$gh" "$@"
fi

# 標準出力は端末へ直送し、標準エラーだけを保存せずに検査する。
# grep -q は途中でパイプを閉じて gh の終了コードを変え得る。
unsetopt MULTIOS ERR_EXIT
{
  "$gh" "$@" 2>&1 >&3 |
    "$tee" /dev/stderr |
    "$grep" -Ei 'This API operation needs the "[^"]+" scope|insufficient OAuth scopes|Resource not accessible by personal access token|Your token has not been granted the required scopes' >/dev/null
  results=("${pipestatus[@]}")
} 3>&1
setopt ERR_EXIT
if (( results[1] != 1 || results[3] != 0 )); then
  exit "$results[1]"
fi

# 更新や標準入力を消費する操作は再実行せず、読み取りと判断できるものだけ確認する。
if (( $# == 2 )) && {
  [[ $1 == (ssh-key|gpg-key|secret|variable|project|repo|pr|issue|workflow|run|release) && $2 == list ]] ||
  [[ $1 == api && $2 != -* && $2 != *://* && $2 != (graphql|/graphql) ]]
}; then
  if read -r 'answer?権限が不足しています。YubiKey を使って再実行しますか？ [y/N] ' &&
     [[ $answer == (y|Y|yes) ]]; then
    exec "$privileged" "$@"
  fi
else
  print -u2 '権限が不足しています。実行結果を確認し、必要なら gh-privileged で実行してください。'
fi
exit "$results[1]"
