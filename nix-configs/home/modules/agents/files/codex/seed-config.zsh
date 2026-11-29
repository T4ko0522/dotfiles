#!/usr/bin/env zsh
set -euo pipefail

codex_dir=$1
codex_cfg="$codex_dir/config.toml"
codex_tmpl=$2

mkdir -p "$codex_dir"
if [ -L "$codex_cfg" ] || [ ! -e "$codex_cfg" ]; then
  rm -f "$codex_cfg"
  cp "$codex_tmpl" "$codex_cfg"
  chmod u+w "$codex_cfg"
fi
