#!/usr/bin/env zsh
set -euo pipefail

for target in "$@"; do
  if { [ -e "$target" ] || [ -L "$target" ]; } \
    && [ ! -e "$target/.agent-skills-managed.json" ]; then
    exit 0
  fi
done

exit 1
