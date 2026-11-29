# Reconcile the explicitly configured desktop apps in the current GUI session.
setopt EXTENDED_GLOB
fail() {
  printf 'mac-mode: %s\n' "$*" >&2
  exit 1
}

if [[ $# != 1 || $1 != (desktop|server|status|reconcile) ]]; then
  printf 'usage: mac-mode desktop|server|status\n' >&2
  exit 2
fi
mkdir -p -m 700 -- "$MAC_MODE_DIRECTORY" || fail 'could not create state directory'
# Keep this inode so old and new generations use the same flock(2) lock.
exec 9>>"$MAC_MODE_DIRECTORY/lock" || fail 'could not open mode lock'
flock -x 9 || fail 'could not lock mode'

action=$1
mode_file="$MAC_MODE_DIRECTORY/mode"
mode=desktop
if [[ -e $mode_file ]]; then
  mode=$(cat -- "$mode_file") || fail 'could not read saved mode'
  mode=${${mode##[[:space:]]#}%%[[:space:]]#}
fi
if [[ $action == (desktop|server) ]]; then
  mode=$action
  temporary=$(mktemp "$MAC_MODE_DIRECTORY/.mode.XXXXXXXX") || fail 'could not create mode file'
  trap '[[ -z ${temporary:-} ]] || rm -f -- "$temporary"' EXIT
  printf '%s\n' "$mode" > "$temporary" && sync "$temporary" &&
    mv -f -- "$temporary" "$mode_file" || fail 'could not save mode'
  temporary=
  sync "$MAC_MODE_DIRECTORY" || fail 'could not sync state directory'
fi
[[ $mode == (desktop|server) ]] || fail "invalid saved mode: $mode"
[[ $action != status ]] || printf 'desired: %s\n' "$mode"

work_directory=$(mktemp -d "$MAC_MODE_DIRECTORY/.command.XXXXXXXX") || fail 'could not create command directory'
trap 'rm -rf -- "$work_directory"; [[ -z ${temporary:-} ]] || rm -f -- "$temporary"' EXIT

execute() {
  local result
  timeout --kill-after=1s 20s "$@" > "$work_directory/stdout" 2> "$work_directory/stderr"
  result=$?
  command_output=$(<"$work_directory/stdout")
  command_error=$(<"$work_directory/stderr")
  return "$result"
}

checked() {
  if execute "$@"; then
    printf '%s\n' "$command_output"
  else
    printf '%s\n' "${command_error:-command failed: $1}" >&2
    return 1
  fi
}

job_status() {
  if execute /bin/launchctl print "$service"; then
    if [[ $command_output == *'state = running'* ]]; then
      printf 'running\n'
    else
      printf 'loaded\n'
    fi
  elif [[ $command_error == *'Could not find service'* ]]; then
    printf 'unloaded\n'
  else
    printf '%s\n' "${command_error:-could not observe launchd job}" >&2
    return 1
  fi
}

application_status() {
  checked /usr/bin/osascript -l JavaScript "$MAC_MODE_HELPER" "$bundle_id" "${1:-status}"
}

wait_for() {
  local observe=$1 expected=$2 description=$3 observed now
  local -F deadline
  now=$(checked /usr/bin/osascript -l JavaScript "$MAC_MODE_HELPER" uptime) || return 1
  deadline=$((now + 15))
  while true; do
    observed=$("$observe") || return 1
    [[ $observed != $expected ]] || return 0
    now=$(checked /usr/bin/osascript -l JavaScript "$MAC_MODE_HELPER" uptime) || return 1
    if ((now >= deadline)); then
      printf 'timed out waiting for %s\n' "$description" >&2
      return 1
    fi
    sleep 0.2
  done
}

reconcile() {
  local job application error_message observed_job
  job=$(job_status)
  application=$(application_status)
  if [[ $mode == desktop ]]; then
    if [[ $job == unloaded ]]; then
      if ! execute /bin/launchctl bootstrap "$domain" "$plist"; then
        error_message=$command_error
        observed_job=$(job_status) || return 1
        [[ $observed_job != unloaded ]] || { printf '%s\n' "${error_message:-bootstrap failed}" >&2; return 1; }
      fi
      job=$(job_status)
    fi
    if [[ $job != running && $application == running ]]; then
      application_status terminate >/dev/null
      wait_for application_status stopped 'normal application exit before restart'
    fi
    if [[ $job != running || $application != running ]]; then
      checked /bin/launchctl kickstart "$service" >/dev/null
    fi
    wait_for application_status running 'application startup'
    wait_for job_status running 'launchd job startup'
  else
    if [[ $application == running ]]; then
      application_status terminate >/dev/null
    fi
    wait_for application_status stopped 'normal application exit'
    if [[ $job != unloaded ]]; then
      if ! execute /bin/launchctl bootout "$service"; then
        error_message=$command_error
        observed_job=$(job_status) || return 1
        [[ $observed_job == unloaded ]] || { printf '%s\n' "${error_message:-bootout failed}" >&2; return 1; }
      fi
    fi
    wait_for job_status unloaded 'launchd job removal'
    wait_for application_status stopped 'application exit'
  fi
}

domain="gui/$UID"
checked /bin/launchctl print "$domain" >/dev/null || fail 'could not observe GUI session'
targets=$(jq -ce '.[]' "$MAC_MODE_TARGETS") || fail 'could not read application targets'
failed=0
for target in ${(f)targets}; do
  name=$(jq -er '.name' <<< "$target") || fail 'target has no name'
  (
    setopt ERR_EXIT PIPE_FAIL
    label=$(jq -er '.label' <<< "$target")
    plist=$(jq -er '.plist' <<< "$target")
    app_path=$(jq -er '.appPath' <<< "$target")
    bundle_id=$(checked /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app_path/Contents/Info.plist")
    service="$domain/$label"
    if [[ $action == status ]]; then
      job=$(job_status)
      application=$(application_status)
      printf '%s: job=%s application=%s\n' "$name" "$job" "$application"
    else
      reconcile
      printf '%s: %s\n' "$name" "$mode"
    fi
  ) 2> "$work_directory/target-error"
  if (( $? != 0 )); then
    printf '%s: %s\n' "$name" "$(<"$work_directory/target-error")" >&2
    failed=1
  fi
done
exit "$failed"
