#!/usr/bin/env bash
set -euo pipefail

targets="$RUNNER_TEMP/nix-build-cache-targets"
cache_dir="$RUNNER_TEMP/nix-build-cache/$CACHE_GROUP"

case "${1:-}" in
  resolve)
    nix eval --impure --json --expr '
      let
        flake = builtins.getFlake (toString ./.);
        desktop = flake.nixosConfigurations.desktop;
        laptop = flake.nixosConfigurations.laptop;
        inherit (laptop._module.args.localPackages) serpantinum;
        groups = {
          shared = [
            flake.inputs.arto.packages.x86_64-linux.default
            flake.inputs.dux-shell.packages.x86_64-linux.default
            serpantinum
            serpantinum.serpantinum-core
            serpantinum.serpantinum-gamma
            serpantinum.serpantinum-audio
            laptop.config.hardware.nvidia.package.open
            flake.inputs.vicinae.packages.x86_64-linux.default
          ];
          desktop = [
            desktop.config.services.wivrn.package
            desktop.config.services.keyveil.package
          ];
        };
      in
      map (pkg: pkg.drvPath + "^out") (builtins.getAttr (builtins.getEnv "CACHE_GROUP") groups)
    ' | jq -er '.[]' > "$targets"
    digest=$(sha256sum "$targets")
    printf '%s=%s%s\n' "$CACHE_GROUP" "$CACHE_PREFIX" "${digest%% *}" >> "$GITHUB_OUTPUT"
    ;;
  stage)
    if [[ -f "$cache_dir/public-key" ]]; then
      previous="$RUNNER_TEMP/previous-nix-build-cache"
      mv -- "$cache_dir" "$previous"
      cache_public_key=$(< "$previous/public-key")
      export NIX_CONFIG="$NIX_CONFIG
      extra-substituters = file://$previous
      extra-trusted-public-keys = $cache_public_key"
    fi

    outputs="$RUNNER_TEMP/nix-build-cache-outputs"
    paths="$RUNNER_TEMP/nix-build-cache-paths"
    nix build --out-link "$RUNNER_TEMP/nix-build-cache-result" --print-out-paths --stdin \
      < "$targets" > "$outputs"
    # Keep outputs built here or restored from Actions. Hosts can fetch other references directly.
    {
      cat "$outputs"
      nix path-info --recursive --json --json-format 1 --sigs --stdin < "$outputs" |
        jq -r 'to_entries[] | select((.value.signatures // []) | all(startswith("actions-nix-cache-"))) | .key'
    } | sort -u > "$paths"

    mkdir -p "$cache_dir"
    printf 'StoreDir: /nix/store\nWantMassQuery: 1\nPriority: 10\n' > "$cache_dir/nix-cache-info"
    key_file=$(mktemp "$RUNNER_TEMP/nix-build-cache-key.XXXXXX")
    trap 'unlink "$key_file"' EXIT
    nix key generate-secret --key-name "actions-nix-cache-$CACHE_GROUP-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT" > "$key_file"
    nix key convert-secret-to-public < "$key_file" > "$cache_dir/public-key"
    bash "$GITHUB_WORKSPACE/.cf-edgenix/scripts/stage-new.sh" "$paths" "$cache_dir" "$key_file" 3

    size=$(du -sb -- "$cache_dir" | cut -f1)
    printf 'Staged %s paths in %s bytes\n' "$(wc -l < "$paths")" "$size"
    if (( size > 2000000000 )); then
      printf 'Build cache exceeds the 2 GB entry limit\n' >&2
      exit 1
    fi
    ;;
  *)
    printf 'Usage: %s {resolve|stage}\n' "$0" >&2
    exit 2
    ;;
esac
