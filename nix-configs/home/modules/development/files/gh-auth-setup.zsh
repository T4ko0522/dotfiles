current_scopes=$(gh auth status --active --hostname github.com --json hosts \
  --jq '.hosts["github.com"][] | select(.active and .state == "success") | .scopes' 2>/dev/null || true)

if [[ -z "$current_scopes" ]]; then
  exec gh auth login --hostname github.com --git-protocol https --scopes "${(j:,:)required_scopes}"
fi

current=(${(s:,:)current_scopes// /})
current=(${(o)current})
required_scopes=(${(o)required_scopes})
if [[ "$current" == "$required_scopes" ]]; then
  echo "gh already has the declared scopes."
  exit 0
fi

exec gh auth refresh --hostname github.com --reset-scopes --scopes "${(j:,:)required_scopes}"
