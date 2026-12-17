work=$1
shift
umask 077
print -r -- "作業場所  ${(qqqq)PWD}"
print -r -- "実行内容  sudo -k -- ${(qqqq)@}"
print '内容を確認し、許可する場合だけ YubiKey にタッチしてください。中止は Ctrl+C です。'
unsetopt ERR_EXIT
/run/wrappers/bin/sudo -k -- "$@" | tee "$work/output"
rc=$?
print -r -- "$rc" > "$work/result"
if (( rc != 0 )); then
  read -r "?終了コード $rc。Enter で閉じる "
fi
exit "$rc"
