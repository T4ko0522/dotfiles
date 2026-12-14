cache=$WALLPAPER_WORKSHOP_CACHE
manifest="$cache/projects.json"
previews="$cache/previews"

workshop_roots() {
  local override=${LWE_STEAM_WORKSHOP_DIR:-}
  if [[ -n "$override" ]]; then
    if [[ "$override" != /* ]]; then
      print -u2 -- "LWE_STEAM_WORKSHOP_DIR must be an absolute directory path."
      return 2
    fi
    printf '%s\0' "$override"
    return
  fi

  local -a steam_roots=(
    "$HOME/.local/share/Steam"
    "$HOME/.steam/steam"
    "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"
    "$HOME/snap/steam/common/.local/share/Steam"
  )
  local -a match
  local steam file line folder
  local path_entry='^[[:space:]]*"(path|[0-9]+)"[[:space:]]+"(/[^"]+)"'

  for steam in "${steam_roots[@]}"; do
    printf '%s\0' "$steam/steamapps/workshop/content/431960"
  done
  for steam in "${steam_roots[@]}"; do
    for file in "$steam/steamapps/libraryfolders.vdf" "$steam/config/libraryfolders.vdf"; do
      [[ -r "$file" ]] || continue
      while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ $path_entry ]]; then
          folder=${match[2]//\\\\/\\}
          printf '%s\0' "$folder/steamapps/workshop/content/431960"
        fi
      done < "$file"
    done
  done
}

index_projects() {
  local roots root project id title filename preview override candidate extension link
  local -A indexed=() current_links=() preview_stat link_stat
  local -a formats=(jpg jpeg png gif webp bmp)
  zmodload zsh/stat

  roots=$(workshop_roots)
  for root in "${(@0)roots}"; do
    [[ -n "$root" ]] || continue
    for project in "$root"/*(N-/); do
      id=${project:t}
      [[ "$id" == <-> && -z "${indexed[$id]:-}" && -f "$project/project.json" ]] || continue

      {
        IFS= read -r -d '' title && IFS= read -r -d '' filename
      } < <(jq -j '
        objects | (.title | if type == "string" then gsub("\u0000"; "") else "" end), "\u0000",
          (.preview | if type == "string" then gsub("\u0000"; "") else "" end), "\u0000"
      ' "$project/project.json" 2>/dev/null) || continue

      preview=$WALLPAPER_WORKSHOP_FALLBACK
      override="$WALLPAPER_WORKSHOP_THUMBNAILS/$id.webp"
      if [[ -f "$override" && -r "$override" ]]; then
        preview=$override
      elif [[ -n "$filename" && "$filename" == "${filename:t}" && -f "$project/$filename" ]]; then
        candidate="$project/$filename"
        extension=${candidate:e:l}
        if (( ${formats[(Ie)$extension]} )); then
          preview=$candidate
        fi
      fi
      if [[ "$preview" == "$WALLPAPER_WORKSHOP_FALLBACK" ]]; then
        for extension in "${formats[@]}"; do
          if [[ -f "$project/preview.$extension" ]]; then
            preview="$project/preview.$extension"
            break
          fi
        done
      fi

      zstat -H preview_stat -- "$preview" 2>/dev/null || continue
      link="workshop-$id.${preview:e:l}"
      if ! zstat -L -H link_stat -- "$previews/$link" 2>/dev/null || [[ "$link_stat[link]" != "$preview" ]]; then
        ln -sfnT -- "$preview" "$previews/$link"
      fi
      indexed[$id]=1
      current_links[$link]=1
      printf '%s\0' "$id" "${title:-$id}" "$project" \
        "$preview_stat[device]-$preview_stat[inode]-$preview_stat[mtime]-$preview_stat[ctime]-$preview_stat[size]"
    done
  done
  for link in "$previews"/workshop-<->.*(N@); do
    if [[ -z "${current_links[${link:t}]:-}" ]]; then
      rm -- "$link"
    fi
  done
}

refresh_catalogue() {
  local temporary
  umask 077
  mkdir -p -- "$previews"
  exec 9>"$cache/refresh.lock"
  flock 9
  temporary=$(mktemp "$cache/.projects.XXXXXX")
  trap "rm -f -- ${(q)temporary}" EXIT

  index_projects | jq -Rsc '
    split("\u0000") as $fields
    | [range(0; ($fields | length) - 1; 4) as $i
        | {key: $fields[$i], value: {
            title: $fields[$i + 1], project: $fields[$i + 2], previewRevision: $fields[$i + 3]
          }}]
    | from_entries
  ' > "$temporary"

  mv -fT -- "$temporary" "$manifest"
  print -r -- "$previews"
}

find_project() {
  local id=$1 roots=$2 root
  [[ "$id" == <-> ]] || return 1
  for root in "${(@0)roots}"; do
    if [[ -n "$root" && -f "$root/$id/project.json" ]]; then
      print -r -- "$root/$id"
      return 0
    fi
  done
  return 1
}

read_state() {
  if [[ -s "$WALLPAPER_WORKSHOP_SELECTION" ]]; then
    jq -ce 'objects' "$WALLPAPER_WORKSHOP_SELECTION"
  else
    print -- '{}'
  fi
}

save_state() {
  local state=$1 pending
  umask 077
  mkdir -p -- "${WALLPAPER_WORKSHOP_SELECTION:h}"
  pending=$(mktemp "${WALLPAPER_WORKSHOP_SELECTION:h}/.selected.XXXXXX")
  if ! print -r -- "$state" > "$pending" || ! mv -fT -- "$pending" "$WALLPAPER_WORKSHOP_SELECTION"; then
    rm -f -- "$pending"
    return 1
  fi
}

play_wallpaper() {
  "$WALLPAPER_RUN_WITH_ENGINE" "$WALLPAPER_ENGINE_CLI" --assets-dir "$WALLPAPER_ASSETS_DIR" \
    --screen-root "$1" --bg "$2" --scaling "$3" >/dev/null
}

random_candidate() {
  local group=$1 roots=$2 current=$3 candidate project
  while IFS= read -r candidate; do
    if project=$(find_project "$candidate" "$roots"); then
      print -r -- "$project"
      return 0
    fi
  done < <(
    jq -r --arg group "$group" --argjson current "$current" '
      to_entries[] | select(.value == $group and (.key as $id | $current | index($id) == null)) | .key
    ' "$WALLPAPER_THEME_GROUPS" | shuf
  )
  return 1
}

rotate_assignments() {
  local mode=$1 group=${2:-} outputs=${3:-}
  local state active targets current roots now monitor project id scaling unavailable=0 result=0
  local -a updated=()

  exec 9>"$XDG_RUNTIME_DIR/wallpaper-preset.lock"
  flock 9
  if [[ -e "$WALLPAPER_ECO_MODE_FILE" ]]; then
    [[ "$mode" == rotate ]] && return 0
    print -u2 -- "Wallpaper Engine is disabled by eco mode."
    return 1
  fi
  state=$(read_state)
  if [[ "$mode" == rotate ]] && jq -e '(.random // {}) | length == 0' <<< "$state" >/dev/null; then
    return 0
  fi
  now=$(date +%s)
  active=$(niri msg --json outputs | jq -c 'with_entries(select(.value.current_mode != null and .value.logical != null))')
  targets=$(jq -cn --argjson active "$active" --argjson state "$state" \
    --arg group "$group" --arg outputs "$outputs" --argjson now "$now" '
      ($outputs | split(",")) as $requested
      | if $group != "" then
          $active | with_entries(select($outputs == "all" or (.key as $output | $requested | index($output))) | .value = $group)
        else
          ($state.random // {}) | with_entries(select(.key as $output | ($active | has($output))) |
            select(.value.next <= $now) | .value = .value.group)
        end
    ')
  if [[ "$targets" == '{}' ]]; then
    [[ "$mode" == rotate ]] && return 0
    print -u2 -- "No active outputs selected for random wallpaper."
    return 1
  fi

  local engine_state=$WALLPAPER_ENGINE_STATE
  [[ -r "$engine_state" ]] || engine_state=/dev/null
  current=$(jq -cn --argjson state "$state" --argjson active "$active" --slurpfile engine_state "$engine_state" '
    ($state | del(.random) | with_entries(select(.key as $output | $active | has($output))))
    + (($engine_state[0].saved.assignments // {}) | with_entries(
      select(.key as $output | $active | has($output))
      | .value = (.value.wallpaper.source
          | if .kind == "path" then .path | sub("/+$"; "") | split("/") | last
            elif .kind == "workshop" then .id | tostring else empty end)))
  ')
  roots=$(workshop_roots)

  # Apply sequentially so a failed update never frees the old wallpaper for another output.
  while IFS= read -r -d '' monitor &&
        IFS= read -r -d '' group &&
        IFS= read -r -d '' scaling; do
    if ! project=$(random_candidate "$group" "$roots" "$(jq -c '[.[]]' <<< "$current")"); then
      (( unavailable += 1 ))
      continue
    fi
    id=${project:t}
    if play_wallpaper "$monitor" "$project" "$scaling"; then
      current=$(jq -c --arg monitor "$monitor" --arg id "$id" '.[$monitor] = $id' <<< "$current")
      state=$(jq -c --arg monitor "$monitor" --arg id "$id" --arg group "$group" --argjson now "$now" '
        .[$monitor] = $id | .random[$monitor] = {group: $group, next: ($now + 3600)}
      ' <<< "$state")
      save_state "$state"
      updated+=("$monitor" "$id")
    else
      result=1
      print -u2 -- "Wallpaper Engine failed to apply the wallpaper on $monitor."
    fi
  done < <(jq -j --argjson scaling "$WALLPAPER_WORKSHOP_SCALING" '
    to_entries[] | .key, "\u0000", .value, "\u0000", ($scaling[.key] // "default"), "\u0000"
  ' <<< "$targets")

  if [[ "$mode" == random ]]; then
    if (( ${#updated} == 0 || unavailable > 0 )); then
      print -u2 -- "No unused wallpaper in the selected color group for one or more outputs."
      return 1
    fi
    jq -cn --args '$ARGS.positional | [range(0; length; 2) as $i | {key: .[$i], value: .[$i + 1]}] | from_entries' "${updated[@]}"
  fi
  return "$result"
}

dp1_wallpaper() {
  local id=$1 roots=$2 group candidate
  group=$(jq -r --arg id "$id" '.[$id] // empty' "$WALLPAPER_THEME_GROUPS")
  while IFS= read -r candidate; do
    if find_project "$candidate" "$roots" >/dev/null; then
      print -r -- "$candidate"
      return 0
    fi
  done < <(jq -r --arg group "$group" '.[$group][]?' <<< "$WALLPAPER_WORKSHOP_DP1_GROUPS")
}

apply_assignments() {
  local mode=$1 id=${2:-} outputs=${3:-} saved selection roots dp1="" monitor scaling project
  local result=0
  local fixed=false
  local -a monitors=() applied=()
  local -A projects=() scalings=() jobs=()

  if [[ "$mode" == apply || "$mode" == apply-output ]]; then
    fixed=true
  fi

  if [[ -e "$WALLPAPER_ECO_MODE_FILE" ]]; then
    if [[ "$fixed" == false ]]; then
      return 0
    fi
    print -u2 -- "Wallpaper Engine is disabled by eco mode."
    return 1
  fi

  exec 9>"$XDG_RUNTIME_DIR/wallpaper-preset.lock"
  flock 9
  saved=$(read_state)
  if [[ "$mode" == restore-random ]] && jq -e '(.random // {}) | length == 0' <<< "$saved" >/dev/null; then
    return 0
  fi
  roots=$(workshop_roots)
  if [[ "$mode" == apply ]]; then
    dp1=$(dp1_wallpaper "$id" "$roots")
  fi
  selection=$(niri msg --json outputs | jq -c \
    --arg outputs "$outputs" --arg id "$id" --argjson saved "$saved" --arg dp1 "$dp1" --arg mode "$mode" '
      ($outputs | split(",")) as $requested
      | with_entries(select(.value.current_mode != null and .value.logical != null)) as $active
      | $active
      | with_entries(
          .key as $monitor
          | if $id == "" then
              select($mode != "restore-random" or (($saved.random // {}) | has($monitor)))
              | .value = $saved[$monitor] | select(.value | strings | test("^[0-9]+$"))
            else
              select($outputs == "all" or ($requested | index($monitor) != null))
              | .value = $id
            end
        )
      | if $mode == "apply" and length > 0 and ($active | has("DP-1"))
          and (has("DP-1") or (($saved.random // {}) | has("DP-1") | not)) then
          if $dp1 == "" then del(.["DP-1"]) else .["DP-1"] = $dp1 end
        else . end
    ')

  if [[ "$fixed" == true ]] && jq -e --argjson selection "$selection" '
    . as $state | any((.random // {}) | keys[]; . as $output |
      ($selection | has($output) | not) and any($selection[]; . == $state[$output]))
  ' <<< "$saved" >/dev/null; then
    print -u2 -- "The wallpaper is already in use by another output in random mode."
    return 1
  fi

  while IFS= read -r -d '' monitor &&
        IFS= read -r -d '' id &&
        IFS= read -r -d '' scaling; do
    if ! project=$(find_project "$id" "$roots"); then
      if [[ "$fixed" == true ]]; then
        print -u2 -- "Workshop wallpaper is not installed: $id"
        return 1
      fi
      continue
    fi
    monitors+=("$monitor")
    projects[$monitor]=$project
    scalings[$monitor]=$scaling
  done < <(jq -j --argjson scaling "$WALLPAPER_WORKSHOP_SCALING" '
    to_entries[] | .key as $monitor
    | $monitor, "\u0000", .value, "\u0000", ($scaling[$monitor] // "default"), "\u0000"
  ' <<< "$selection")
  if (( ${#monitors} == 0 )); then
    if [[ "$fixed" == false ]]; then
      return 0
    fi
    print -u2 -- "No wallpaper can be applied to the selected outputs."
    return 1
  fi

  # The CLI waits for each target in a multi-output invocation. Submit one
  # client per output to the same daemon, then wait for every result.
  for monitor in "${monitors[@]}"; do
    play_wallpaper "$monitor" "${projects[$monitor]}" "${scalings[$monitor]}" &
    jobs[$monitor]="$!"
  done
  for monitor in "${monitors[@]}"; do
    if wait "${jobs[$monitor]}"; then
      applied+=("$monitor")
    else
      result=$?
      print -u2 -- "Wallpaper Engine failed to apply the wallpaper on $monitor."
    fi
  done

  if [[ "$fixed" == true ]] && (( ${#applied} > 0 )); then
    selection=$(jq -c --args '
      $ARGS.positional as $applied | with_entries(select(.key | IN($applied[])))
    ' "${applied[@]}" <<< "$selection")
    saved=$(jq -c --argjson selection "$selection" '
      . + $selection | reduce ($selection | keys[]) as $output (. ; del(.random[$output]))
    ' <<< "$saved")
    save_state "$saved"
  fi
  return "$result"
}

case "${1:-}" in
  refresh)
    refresh_catalogue
    ;;
  catalogue)
    directory=$previews
    if [[ ! -r "$manifest" || ! -d "$previews" ]]; then
      manifest=/dev/null
      directory=
    fi
    jq -cn --argjson groupNames "$WALLPAPER_WORKSHOP_GROUP_NAMES" \
      --arg directory "$directory" \
      --slurpfile groups "$WALLPAPER_THEME_GROUPS" --slurpfile projects "$manifest" '
      {
        directory: $directory,
        groups: $groupNames,
        projects: (($projects[0] // {}) | with_entries(
          .key as $id
          | select($groups[0] | has($id))
          | .value = {title: .value.title, group: $groups[0][$id], previewRevision: .value.previewRevision}
        ))
      }
    '
    ;;
  apply|apply-output)
    if (( $# != 3 )); then
      print -u2 -- "usage: wallpaper-workshop apply <id> <all|comma-separated-outputs>"
      print -u2 -- "       wallpaper-workshop apply-output <id> <output>"
      exit 2
    fi
    if [[ "$2" != <-> ]]; then
      print -u2 -- "Invalid Workshop ID: $2"
      exit 2
    fi
    if [[ "$1" == apply-output && ( -z "$3" || "$3" == all || "$3" == *,* ) ]]; then
      print -u2 -- "Expected one output: $3"
      exit 2
    fi
    apply_assignments "$1" "$2" "$3"
    ;;
  random)
    if (( $# != 3 )) || ! jq -e --arg group "${2:-}" 'index($group) != null' <<< "$WALLPAPER_WORKSHOP_GROUP_NAMES" >/dev/null; then
      print -u2 -- "usage: wallpaper-workshop random <color-group> <all|comma-separated-outputs>"
      exit 2
    fi
    rotate_assignments random "$2" "$3"
    ;;
  rotate)
    rotate_assignments rotate
    ;;
  restore|restore-random)
    apply_assignments "$1"
    ;;
  *)
    print -u2 -- "usage: wallpaper-workshop <refresh|catalogue|apply|apply-output|random|rotate|restore|restore-random>"
    exit 2
    ;;
esac
