function ensure_zcompiled {
  local src=$1
  if [[ -z "$src" || "$src" == /proc/self/fd/* || "$src" == /dev/fd/* || ! -f "$src" ]]; then
    return
  fi
  local zwc="$src.zwc"
  local dir="${src:h}"
  if [[ ! -w "$dir" ]]; then
    return
  fi
  if [[ ! -r "$zwc" || "$src" -nt "$zwc" ]]; then
    zcompile "$src"
  fi
}

function source {
  ensure_zcompiled "$1"
  builtin source "$1"
}
