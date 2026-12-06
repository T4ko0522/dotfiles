#!/usr/bin/env bash
set -euo pipefail

while true; do
  read -r memory swap < <(awk '
    /^MemAvailable:/ { memory = int($2 / 1024) }
    /^SwapFree:/ { swap = int($2 / 1024) }
    END { print memory, swap }
  ' /proc/meminfo)
  read -r oom_kills < <(awk '
    /^oom_kill / { count = $2 }
    END { print count + 0 }
  ' /proc/vmstat)
  read -r load _ < /proc/loadavg
  read -r store_free temp_free < <(
    df -Pm /nix/store "$RUNNER_TEMP" | awk 'NR == 2 { store = $4 } NR == 3 { print store, $4 }'
  )
  largest_process=$(ps -eo rss=,comm= --sort=-rss | awk 'NR == 1 { printf "%s:%d", $2, $1 / 1024 }')

  broker_response=$(curl --silent --output /dev/null --write-out '%{http_code}' \
    --connect-timeout 3 --max-time 5 https://broker.actions.githubusercontent.com/ || true)
  sample="free MiB: RAM=$memory swap=$swap store=$store_free temp=$temp_free; OOM=$oom_kills load=$load broker=$broker_response RSS=$largest_process"
  printf '[publish runner] %s\n' "$sample"

  interval=30
  if (( memory < 2048 || swap < 512 )); then
    interval=10
  fi
  sleep "$interval"
done
