desktopFile="$out/share/applications/codex-desktop.desktop"
if [ -e "$desktopFile" ]; then
  desktopTarget="$(readlink -f "$desktopFile")"
  rm -f "$desktopFile"
  @gnugrep@/bin/grep -Fq '@basePackage@/bin/codex-desktop' "$desktopTarget"
  oldPattern=$(printf '%s\n' '@basePackage@/bin/codex-desktop' | @gnused@/bin/sed 's/[][\\.^$*]/\\&/g')
  @gnused@/bin/sed "s|$oldPattern|$out/bin/codex-desktop|g" \
    "$desktopTarget" > "$desktopFile"
fi
