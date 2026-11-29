mkdir -p -- "$VICINAE_THEME_DIR"
pending=$(mktemp -d "$VICINAE_THEME_DIR/.wallpaper.XXXXXX")
trap 'rm -f -- "$pending/dark" "$pending/light"; rmdir -- "$pending"' EXIT

for variant in dark light; do
  {
    printf '[meta]\nname = "Wallpaper (%s)"\ndescription = "Colors generated from the desktop wallpaper"\nvariant = "%s"\ninherits = "vicinae-%s"\n' "$variant" "$variant" "$variant"
    if [[ -r "$WALLPAPER_PALETTE" ]]; then
      jq -er --arg variant "$variant" '
        def color($role):
          .colors[$role][$variant].color
          | if type == "string" and test("^#[0-9a-fA-F]{6}$") then . else error("Invalid color: " + $role) end;
        def table($name; $entries):
          "", ("[colors." + $name + "]"), ($entries | to_entries[] | "\(.key) = \(.value | @json)");
        table("core"; {
          accent: color("primary"),
          accent_foreground: color("on_primary"),
          background: color("surface"),
          foreground: color("on_surface"),
          secondary_background: color("surface_container"),
          border: color("outline_variant")
        }),
        table("text"; { muted: color("on_surface_variant"), danger: color("error") }),
        table("list.item.selection"; {
          background: color("secondary_container"),
          foreground: color("on_secondary_container"),
          secondary_background: color("secondary_container"),
          secondary_foreground: color("on_secondary_container")
        })
      ' "$WALLPAPER_PALETTE"
    fi
  } > "$pending/$variant"
done

for variant in dark light; do
  mv -fT -- "$pending/$variant" "$VICINAE_THEME_DIR/wallpaper-$variant.toml"
done
