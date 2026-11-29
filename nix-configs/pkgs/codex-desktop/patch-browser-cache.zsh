set -eu

cacheRoot="${CODEX_HOME:-$HOME/.codex}/plugins/cache/openai-bundled"

for pluginId in browser chrome; do
  bundledClient="@appDir@/resources/plugins/openai-bundled/plugins/$pluginId/scripts/browser-client.mjs"
  pluginCache="$cacheRoot/$pluginId"

  [ -f "$bundledClient" ] && [ -d "$pluginCache" ] || continue

  while IFS= read -r -d "" cacheDir; do
    cacheClient="$cacheDir/scripts/browser-client.mjs"
    [ -f "$cacheClient" ] && [ ! -L "$cacheClient" ] || continue
    @gnugrep@/bin/grep -Eq \
      'codexLinuxPerUserBrowserSocketDir|codexLinuxIabSocketScope' \
      "$cacheClient" || continue

    @coreutils@/bin/install -m 0644 "$bundledClient" "$cacheClient"
  done < <(@findutils@/bin/find "$pluginCache" -mindepth 1 -maxdepth 1 -type d -print0)
done
