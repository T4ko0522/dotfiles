let
  palettes = import ./theme-palettes.nix;
  accents = {
    red = [
      palettes.mocha.red
      "#a2214a"
    ];
    orange = [
      palettes.mocha.peach
      "#a63b12"
    ];
    yellow = [
      palettes.mocha.yellow
      "#785400"
    ];
    green = [
      palettes.mocha.green
      "#286523"
    ];
    cyan = [
      "#94e2d5"
      "#12676a"
    ];
    blue = [
      palettes.mocha.blue
      "#2156aa"
    ];
    purple = [
      palettes.mocha.mauve
      "#7235b1"
    ];
    pink = [
      "#f5c2e7"
      "#932770"
    ];
    neutral = [
      "#bac2de"
      "#515875"
    ];
  };

  roles = palette: opposite: accent: secondary: tertiary: onAccent: {
    background = palette.base;
    on_background = palette.fg;
    surface = palette.base;
    surface_bright = palette.surface1;
    surface_dim = palette.mantle;
    surface_tint = accent;
    surface_variant = palette.surface;
    surface_container_lowest = palette.crust;
    surface_container_low = palette.mantle;
    surface_container = palette.surface;
    surface_container_high = palette.surface1;
    surface_container_highest = palette.surface1;
    on_surface = palette.fg;
    on_surface_variant = palette.fg;
    inverse_surface = opposite.base;
    inverse_on_surface = opposite.fg;
    inverse_primary = opposite.blue;
    outline = palette.overlay;
    outline_variant = palette.surface1;
    error = palette.red;
    on_error = onAccent;
    error_container = palette.surface1;
    on_error_container = palette.red;
    primary = accent;
    on_primary = onAccent;
    primary_container = palette.surface1;
    on_primary_container = accent;
    primary_fixed = accent;
    primary_fixed_dim = accent;
    on_primary_fixed = onAccent;
    on_primary_fixed_variant = onAccent;
    inherit secondary tertiary;
    on_secondary = onAccent;
    secondary_container = palette.surface1;
    on_secondary_container = palette.fg;
    secondary_fixed = secondary;
    secondary_fixed_dim = secondary;
    on_secondary_fixed = onAccent;
    on_secondary_fixed_variant = onAccent;
    on_tertiary = onAccent;
    tertiary_container = palette.surface1;
    on_tertiary_container = palette.fg;
    tertiary_fixed = tertiary;
    tertiary_fixed_dim = tertiary;
    on_tertiary_fixed = onAccent;
    on_tertiary_fixed_variant = onAccent;
    scrim = "#000000";
    shadow = "#000000";
    source_color = accent;
  };
in
builtins.mapAttrs (
  _: pair:
  let
    dark =
      roles palettes.mocha palettes.latte (builtins.elemAt pair 0) "#a6adc8" palettes.mocha.lavender
        palettes.mocha.crust;
    light = roles palettes.latte palettes.mocha (builtins.elemAt pair 1) "#565e78" "#51599d" "#ffffff";
  in
  {
    colors = builtins.mapAttrs (role: color: {
      dark.color = color;
      light.color = light.${role};
    }) dark;
  }
) accents
