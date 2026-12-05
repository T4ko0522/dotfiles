#!/usr/bin/env bash
set -euo pipefail

# Commit statuses persist even if the runner cannot upload its job logs.
status_url="$GITHUB_API_URL/repos/$GITHUB_REPOSITORY/statuses/$GITHUB_SHA"
status_context="${RUNNER_DIAGNOSTICS_CONTEXT:-diagnostics/publish-cache}"
run_url="https://github.com/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID/attempts/$GITHUB_RUN_ATTEMPT"
phase_file="$RUNNER_TEMP/publish-diagnostic-phase"

while true; do
  phase=setup
  if [[ -s $phase_file ]]; then
    read -r phase < "$phase_file" || phase=setup
  fi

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
  sample="$phase free MiB: RAM=$memory swap=$swap store=$store_free temp=$temp_free; OOM=$oom_kills load=$load broker=$broker_response RSS=$largest_process"
  printf '[publish runner] %s\n' "$sample"

  body=$(jq -n --arg context "$status_context" --arg description "${sample:0:140}" --arg url "$run_url" \
    '{state:"success", context:$context, description:$description, target_url:$url}')
  if ! curl --silent --show-error --fail --output /dev/null --connect-timeout 4 --max-time 8 \
    -H "Authorization: Bearer $RUNNER_DIAGNOSTICS_TOKEN" -H 'Content-Type: application/json' \
    --data "$body" "$status_url"; then
    printf '[publish runner] sample upload failed\n' >&2
  fi

  interval=30
  if (( memory < 2048 || swap < 512 || store_free < 2048 )); then
    interval=10
  fi
  sleep "$interval"
done
