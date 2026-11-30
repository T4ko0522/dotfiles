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
  local roots root project id title filename preview candidate extension link
  local -A indexed=() current_links=()
  local -a formats=(jpg jpeg png gif webp bmp)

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
      if [[ -n "$filename" && "$filename" == "${filename:t}" && -f "$project/$filename" ]]; then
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

      link="workshop-$id.${preview:e:l}"
      ln -sfnT -- "$preview" "$previews/$link"
      indexed[$id]=1
      current_links[$link]=1
      printf '%s\0' "$id" "${title:-$id}" "$project"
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
    | [range(0; ($fields | length) - 1; 3) as $i
        | {key: $fields[$i], value: {title: $fields[$i + 1], project: $fields[$i + 2]}}]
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

saved_assignments() {
  if [[ -s "$WALLPAPER_WORKSHOP_SELECTION" ]]; then
    jq -ce 'objects | with_entries(select(.value | strings | test("^[0-9]+$")))' \
      "$WALLPAPER_WORKSHOP_SELECTION"
  else
    print -- '{}'
  fi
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
  local mode=$1 id=${2:-} outputs=${3:-} saved selection roots dp1="" monitor scaling project pending
  local result=0
  local -a monitors=() applied=()
  local -A projects=() scalings=() jobs=()

  if [[ -e "$WALLPAPER_ECO_MODE_FILE" ]]; then
    if [[ "$mode" == restore ]]; then
      return 0
    fi
    print -u2 -- "Wallpaper Engine is disabled by eco mode."
    return 1
  fi

  exec 9>"$XDG_RUNTIME_DIR/wallpaper-preset.lock"
  flock 9
  saved=$(saved_assignments)
  roots=$(workshop_roots)
  if [[ "$mode" == apply ]]; then
    dp1=$(dp1_wallpaper "$id" "$roots")
  fi
  selection=$(niri msg --json outputs | jq -c \
    --arg outputs "$outputs" --arg id "$id" --argjson saved "$saved" --arg dp1 "$dp1" '
      ($outputs | split(",")) as $requested
      | with_entries(select(.value.current_mode != null and .value.logical != null)) as $active
      | $active
      | with_entries(
          .key as $monitor
          | if $id == "" then
              .value = $saved[$monitor] | select(.value != null)
            else
              select($outputs == "all" or ($requested | index($monitor) != null))
              | .value = $id
            end
        )
      | if $id != "" and length > 0 and ($active | has("DP-1")) then
          if $dp1 == "" then del(.["DP-1"]) else .["DP-1"] = $dp1 end
        else . end
    ')

  while IFS= read -r -d '' monitor &&
        IFS= read -r -d '' id &&
        IFS= read -r -d '' scaling; do
    if ! project=$(find_project "$id" "$roots"); then
      if [[ "$mode" == apply ]]; then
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
    if [[ "$mode" == restore ]]; then
      return 0
    fi
    print -u2 -- "No wallpaper can be applied to the selected outputs."
    return 1
  fi

  if [[ "$mode" == apply ]]; then
    umask 077
    mkdir -p -- "${WALLPAPER_WORKSHOP_SELECTION:h}"
    pending=$(mktemp "${WALLPAPER_WORKSHOP_SELECTION:h}/.selected.XXXXXX")
    trap "rm -f -- ${(q)pending}" EXIT
  fi

  # The CLI waits for each target in a multi-output invocation. Submit one
  # client per output to the same daemon, then wait for every result.
  for monitor in "${monitors[@]}"; do
    "$WALLPAPER_RUN_WITH_ENGINE" "$WALLPAPER_ENGINE_CLI" "${WALLPAPER_PLAYBACK_ARGS[@]}" \
      --layer background --screen-root "$monitor" --bg "${projects[$monitor]}" \
      --scaling "${scalings[$monitor]}" >/dev/null &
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

  if [[ "$mode" == apply ]] && (( ${#applied} > 0 )); then
    selection=$(jq -c --args '
      $ARGS.positional as $applied | with_entries(select(.key | IN($applied[])))
    ' "${applied[@]}" <<< "$selection")
    jq -c --argjson selection "$selection" '. + $selection' <<< "$saved" > "$pending"
    mv -fT -- "$pending" "$WALLPAPER_WORKSHOP_SELECTION"
  fi
  return "$result"
}

case "${1:-}" in
  refresh)
    refresh_catalogue
    ;;
  catalogue)
    if [[ -r "$manifest" ]]; then
      jq -c --slurpfile groups "$WALLPAPER_THEME_GROUPS" '
        with_entries(
          .key as $id
          | select($groups[0] | has($id))
          | .value = {title: .value.title, group: $groups[0][$id]}
        )
      ' "$manifest"
    else
      print -- '{}'
    fi
    ;;
  apply)
    if (( $# != 3 )); then
      print -u2 -- "usage: wallpaper-workshop apply <id> <all|comma-separated-outputs>"
      exit 2
    fi
    if [[ "$2" != <-> ]]; then
      print -u2 -- "Invalid Workshop ID: $2"
      exit 2
    fi
    apply_assignments apply "$2" "$3"
    ;;
  restore)
    apply_assignments restore
    ;;
  *)
    print -u2 -- "usage: wallpaper-workshop <refresh|catalogue|apply|restore>"
    exit 2
    ;;
esac
