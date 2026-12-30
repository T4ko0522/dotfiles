#!/usr/bin/env bash
set -euo pipefail

hosts=(laptop desktop)

if [[ "$GITHUB_EVENT_NAME" == push ]]; then
  cache_url=$(nix eval --raw --file nix-configs/lib/binary-caches.nix cfEdgeNixUrl)
  response=$(mktemp)
  trap 'unlink "$response"' EXIT
  changed=()

  for host in "${hosts[@]}"; do
    status=$(curl --silent --show-error --retry 2 --connect-timeout 5 --max-time 15 \
      --output "$response" --write-out '%{http_code}' "$cache_url/api/hosts/$host/latest")
    case "$status" in
      200)
        published=$(jq -er --arg host "$host" '
          select(.host == $host and .system == "x86_64-linux" and .status == "published")
          | .toplevelStorePath | select(type == "string" and startswith("/nix/store/"))
        ' "$response") || {
          printf 'Invalid latest build for %s\n' "$host" >&2
          exit 1
        }
        current=$(nix eval --raw --no-update-lock-file ".#nixosConfigurations.$host.config.system.build.toplevel.outPath")
        if [[ "$current" == "$published" ]]; then
          printf '%s: already published, skipping\n' "$host"
          continue
        fi
        printf '%s: output changed\n' "$host"
        ;;
      404) printf '%s: no published build\n' "$host" ;;
      *)
        printf 'Failed to get latest build for %s (HTTP %s)\n' "$host" "$status" >&2
        exit 1
        ;;
    esac
    changed+=("$host")
  done
  hosts=("${changed[@]}")
else
  case "${REQUESTED:-}" in
    '') ;;
    laptop|desktop) hosts=("$REQUESTED") ;;
    *)
      printf 'unknown host: %s\n' "$REQUESTED" >&2
      exit 1
      ;;
  esac
fi

jq -nr --args '
  $ARGS.positional as $hosts |
  (if $hosts == [] then []
   elif $hosts | index("desktop") then ["shared", "desktop"]
   else ["shared"] end) as $groups |
  "hosts=\($hosts | tojson)",
  "groups=\($groups | tojson)",
  "has_targets=\($hosts != [])"
' "${hosts[@]}" >> "$GITHUB_OUTPUT"
