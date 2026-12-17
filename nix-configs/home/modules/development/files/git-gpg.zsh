# Git が署名に使う -bsau のときだけ、初回接続や差し替え後のカードを認識させる。
if (( ${argv[(I)-bsau]} )); then
  gpg --card-status </dev/null >/dev/null
fi
exec gpg "$@"
