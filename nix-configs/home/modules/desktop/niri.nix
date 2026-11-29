{
  config,
  lib,
  keyboardLayout,
  localPackages,
  pkgs,
  ...
}:
let
  c = import ../../../lib/theme.nix;
  cfg = config.t4ko.niri;
  quickShell = config.t4ko.quickShell;
  wallpaper = config.t4ko.wallpaper;
  wallpaperStartupCommands =
    lib.optionalString (wallpaper.fallbackImage != null) ''
      spawn-at-startup "${pkgs.swaybg}/bin/swaybg" "--mode" "${wallpaper.fallbackMode}" "--image" "${wallpaper.fallbackImage}"
    ''
    + ''spawn-at-startup "${lib.getExe wallpaper.restoreCommand}"'';
  lockscreenCommand = lib.getExe config.t4ko.lockscreen.command;
  quickShellAppIdRegex = lib.replaceStrings [ "\\" ] [ "\\\\" ] (lib.escapeRegex quickShell.appId);

  renderMonitor =
    name: output:
    let
      parts =
        lib.optional output.focusAtStartup "    focus-at-startup"
        ++ lib.optional (output.mode != null) "    mode \"${output.mode}\""
        ++ lib.optional (
          output.position != null
        ) "    position x=${toString output.position.x} y=${toString output.position.y}"
        ++ lib.optional (output.transform != null) "    transform \"${output.transform}\"";
    in
    lib.optionalString (parts != [ ]) (
      "output \"${name}\" {\n" + lib.concatMapStrings (p: p + "\n") parts + "}\n\n"
    );
in
{
  options.t4ko.niri.monitors = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          position = lib.mkOption {
            type = lib.types.nullOr (
              lib.types.submodule {
                options = {
                  x = lib.mkOption {
                    type = lib.types.int;
                    default = 0;
                  };
                  y = lib.mkOption {
                    type = lib.types.int;
                    default = 0;
                  };
                };
              }
            );
            default = null;
            description = "Monitor position.";
          };
          transform = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Monitor transform (rotation), e.g. \"90\".";
          };
          mode = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Monitor mode, e.g. \"1920x1080@144.000\".";
          };
          focusAtStartup = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Focus this output at startup (acts as the main monitor).";
          };
        };
      }
    );
    default = { };
    description = "Per-output niri monitor configuration.";
  };

  config.xdg.configFile."niri/config.kdl".text =
    lib.replaceStrings
      [
        "@xkb-layout@"
        "@xkb-model@"
        "@xkb-options@"
        "@crust@"
        "@red@"
        "@lavender@"
        "@surface1@"
        "@blue@"
        "@monitors@"
        "@quick-shell-app-id-regex@"
        "@xwayland-satellite@"
        "@zsh@"
        "@penso-dock@"
        "@wallpaper-startup-commands@"
        "@keybinds@"
      ]
      [
        keyboardLayout.xkbLayout
        keyboardLayout.xkbModel
        keyboardLayout.xkbOptions
        c.crust
        c.red
        c.lavender
        c.surface1
        c.blue
        (lib.concatStrings (lib.mapAttrsToList renderMonitor cfg.monitors))
        quickShellAppIdRegex
        "${localPackages.xwaylandSatellite}/bin/xwayland-satellite"
        (lib.getExe pkgs.zsh)
        (lib.getExe config.t4ko.pensoDock.package)
        wallpaperStartupCommands
        (lib.replaceStrings
          [ "@quick-shell-command@" "@quick-shell-mod-f-command@" "@lockscreen-command@" ]
          [ (lib.getExe quickShell.command) (lib.getExe quickShell.modFCommand) lockscreenCommand ]
          (builtins.readFile ./niri/files/keybinds.kdl)
        )
      ]
      (builtins.readFile ./niri/files/config.kdl);
}
