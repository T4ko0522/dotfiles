if (( ! $# )) || [[ $1 == (auth|alias|extension) ]]; then
  print -u2 'Usage: gh-privileged <command> [args...]（認証・エイリアス・拡張機能の管理は通常の gh を使用）'
  exit 2
fi
if [[ ! -r $identities ]]; then
  print -u2 "YubiKey の識別ファイルがありません: $identities"
  exit 1
fi

# 復号に失敗したときはキーリングの認証に切り替わらないようにする。
token=$(PATH="$pluginBin:$PATH" "$age" -d -i "$identities" "$encryptedToken")
if [[ $token != (ghp_|github_pat_)* || $token == *[[:space:]]* ]]; then
  print -u2 '復号した GitHub PAT の形式が正しくありません。'
  exit 1
fi
export GH_TOKEN="$token"
exec "$gh" "$@"
