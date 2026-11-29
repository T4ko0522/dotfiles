{
  config,
  lib,
  localPackages,
  pkgs,
  ...
}:
let
  palettes = import ../../../lib/theme-palettes.nix;
  desktop = config.t4ko.desktop;
  paletteColor = lib.types.strMatching "#[0-9A-Fa-f]{6}";
  paletteNames = builtins.attrNames palettes.mocha;
in
{
  options.t4ko.desktop = {
    palette = lib.mkOption {
      type = lib.types.enum (builtins.attrNames palettes);
      default = "mocha";
      description = "Catppuccin palette used by Waybar and SwayNotificationCenter.";
    };

    paletteOverrides = lib.mkOption {
      type = lib.types.addCheck (lib.types.attrsOf paletteColor) (
        colors: lib.all (name: builtins.elem name paletteNames) (builtins.attrNames colors)
      );
      default = { };
      example = {
        base = "#20242c";
        fg = "#eceff4";
      };
      description = "Colors that override the selected desktop palette. Use palette keys such as base and fg with #RRGGBB values.";
    };

    paletteColors = lib.mkOption {
      type = lib.types.attrsOf paletteColor;
      readOnly = true;
      internal = true;
      description = "Resolved desktop palette after applying color overrides.";
    };

    paletteCss = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      internal = true;
      description = "Generated GTK stylesheet with the selected desktop palette.";
    };
  };

  config = {
    t4ko.desktop.paletteColors = palettes.${desktop.palette} // desktop.paletteOverrides;
    t4ko.desktop.paletteCss = pkgs.writeText "desktop-palette.css" (
      lib.concatMapAttrsStringSep "" (
        name: color: "@define-color ${name} ${color};\n"
      ) desktop.paletteColors
    );

    home.pointerCursor = {
      package = localPackages.chiffonCursor;
      name = "Chiffon";
      size = 24;
      gtk.enable = true;
      x11.enable = true;
    };

    gtk = {
      enable = true;
      theme = {
        package = pkgs.adw-gtk3;
        name = "adw-gtk3-dark";
      };
      iconTheme = {
        package = pkgs.adwaita-icon-theme;
        name = "Adwaita";
      };
      gtk3.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
      gtk4.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
    };

    dconf.settings = {
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        gtk-theme = "adw-gtk3-dark";
        icon-theme = "Adwaita";
      };
    };
  };
}
