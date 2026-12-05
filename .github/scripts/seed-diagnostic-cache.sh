#!/usr/bin/env bash
set -euo pipefail

cache_dir=${1:?cache directory is required}
targets="$RUNNER_TEMP/diagnostic-cache-targets"
outputs="$RUNNER_TEMP/diagnostic-cache-outputs"
paths="$RUNNER_TEMP/diagnostic-cache-paths"

nix eval --impure --json --expr '
  let
    flake = builtins.getFlake (toString ./.);
    desktop = flake.nixosConfigurations.desktop;
    laptop = flake.nixosConfigurations.laptop;
    serpantinum = laptop._module.args.localPackages.serpantinum;
  in
  map (pkg: pkg.drvPath + "^out") [
    flake.inputs.arto.packages.x86_64-linux.default
    flake.inputs.dux-shell.packages.x86_64-linux.default
    serpantinum
    serpantinum.serpantinum-core
    serpantinum.serpantinum-gamma
    serpantinum.serpantinum-audio
    desktop.config.hardware.nvidia.package.open
    desktop.config.services.wivrn.package
  ]
' | jq -er '.[]' > "$targets"
nix build --out-link "$RUNNER_TEMP/diagnostic-cache-result" --print-out-paths --stdin \
  < "$targets" > "$outputs"

# 既存の substituter に署名付きで存在する依存は、各ホストが直接取得する。
{
  cat "$outputs"
  nix path-info --recursive --json --json-format 1 --sigs --stdin < "$outputs" |
    jq -r 'to_entries[] | select((.value.signatures // []) | length == 0) | .key'
} | sort -u > "$paths"

mkdir -p "$cache_dir"
printf 'StoreDir: /nix/store\nWantMassQuery: 1\nPriority: 10\n' > "$cache_dir/nix-cache-info"
key_file=$(mktemp "$RUNNER_TEMP/diagnostic-cache-key.XXXXXX")
trap 'unlink "$key_file"' EXIT
nix key generate-secret --key-name diagnostic-cache-1 > "$key_file"
nix key convert-secret-to-public < "$key_file" > "$cache_dir/public-key"

# 既存の公開ツールと同じ形式で、ここで指定した出力だけを保存する。
bash "$GITHUB_WORKSPACE/.cf-edgenix/scripts/stage-new.sh" "$paths" "$cache_dir" "$key_file" 3

size=$(du -sb -- "$cache_dir" | cut -f1)
printf 'Staged %s paths in %s bytes\n' "$(wc -l < "$paths")" "$size"
if (( size > 2000000000 )); then
  printf 'Diagnostic cache exceeds the 2 GB limit\n' >&2
  exit 1
fi
