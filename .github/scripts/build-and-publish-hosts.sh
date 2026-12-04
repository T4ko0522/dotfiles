#!/usr/bin/env bash
set -euo pipefail

# Evaluate each host in its own process so its evaluator heap is released before building.
outputs=()
for host in "$@"; do
  printf 'Evaluating NixOS configuration for %s\n' "$host"
  derivation=$(nix eval --raw ".#nixosConfigurations.$host.config.system.build.toplevel.drvPath")
  outputs+=("$derivation^out")
done

printf 'Building evaluated NixOS configurations\n'
nix build --out-link "$RUNNER_TEMP/publish-system" "${outputs[@]}"

# The publisher can reuse the outputs rooted above while it signs and uploads them.
exec bash .cf-edgenix/scripts/publish.sh "$@"
