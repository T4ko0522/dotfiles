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
  desktopShellEnabled = config.t4ko.desktopShell.enable or false;
  desktopShellCommand = lib.getExe config.t4ko.desktopShell.command;
  captureCommand =
    action:
    if desktopShellEnabled then
      ''"${desktopShellCommand}" "capture" "${action}"''
    else
      ''"${lib.getExe localPackages.inir}" "region" "${action}"'';
  classicStartup = lib.optionalString (!desktopShellEnabled) ''
    spawn-at-startup "noctalia"
    spawn-at-startup "${lib.getExe config.t4ko.pensoDock.package}"
  '';
  classicWallpaperRestore = lib.optionalString (!desktopShellEnabled) ''
    spawn-at-startup "${lib.getExe wallpaper.restoreCommand}"
  '';
  wallpaperFallbackCommand = lib.optionalString (wallpaper.fallbackImage != null) (
    lib.replaceStrings
      [ "@swaybg@" "@mode@" "@image@" ]
      [ "${pkgs.swaybg}/bin/swaybg" wallpaper.fallbackMode "${wallpaper.fallbackImage}" ]
      (builtins.readFile ./niri/files/wallpaper-fallback.kdl)
  );
  lockscreenCommand = lib.getExe config.t4ko.lockscreen.command;
  quickShellAppIdRegex = lib.replaceStrings [ "\\" ] [ "\\\\" ] (lib.escapeRegex quickShell.appId);

  monitorTemplate = lib.splitString "\n" (builtins.readFile ./niri/files/monitor.kdl);
  renderMonitor =
    name: output:
    let
      optionalValues = {
        "@focus@" = if output.focusAtStartup then "" else null;
        "@mode@" = output.mode;
        "@x@" = if output.position != null then toString output.position.x else null;
        "@y@" = if output.position != null then toString output.position.y else null;
        "@transform@" = output.transform;
      };
      enabledValues = lib.filterAttrs (_: value: value != null) optionalValues;
      disabledMarkers = builtins.attrNames (lib.filterAttrs (_: value: value == null) optionalValues);
      enabledLines = builtins.filter (
        line: !lib.any (marker: lib.hasInfix marker line) disabledMarkers
      ) monitorTemplate;
      replacements = enabledValues // {
        "@name@" = name;
      };
    in
    lib.optionalString (enabledValues != { }) (
      lib.replaceStrings (builtins.attrNames replacements) (builtins.attrValues replacements) (
        lib.concatStringsSep "\n" enabledLines
      )
      + "\n"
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
                    description = "Horizontal position of the output in the Niri layout.";
                  };
                  y = lib.mkOption {
                    type = lib.types.int;
                    default = 0;
                    description = "Vertical position of the output in the Niri layout.";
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
        "@classic-startup@"
        "@wallpaper-fallback-command@\n"
        "@classic-wallpaper-restore@"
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
        classicStartup
        wallpaperFallbackCommand
        classicWallpaperRestore
        (lib.replaceStrings
          [
            "@quick-shell-command@"
            "@quick-shell-mod-f-command@"
            "@lockscreen-command@"
            "@capture-screenshot-command@"
            "@capture-menu-command@"
            "@capture-record-command@"
            "@capture-ocr-command@"
            "@notifications-command@"
            "@window-switcher-command@"
            "@control-center-command@"
            "@desktop-shell-keybinds@"
          ]
          [
            (lib.getExe quickShell.command)
            (lib.getExe quickShell.modFCommand)
            lockscreenCommand
            (captureCommand "screenshot")
            (captureCommand "menu")
            (captureCommand "record")
            (captureCommand "ocr")
            (
              if desktopShellEnabled then
                ''"${desktopShellCommand}" "notifications"''
              else
                ''"${lib.getExe localPackages.inir}" "sidebarRight" "toggle"''
            )
            (
              if desktopShellEnabled then
                ''"${desktopShellCommand}" "window-switcher"''
              else
                ''"noctalia" "msg" "window-switcher"''
            )
            (
              if desktopShellEnabled then
                ''"${desktopShellCommand}" "control-center"''
              else
                ''"noctalia" "msg" "panel-toggle" "control-center"''
            )
            (lib.optionalString desktopShellEnabled (
              lib.replaceStrings [ "@desktop-shell@" ] [ desktopShellCommand ] (
                builtins.readFile ./niri/files/desktop-shell-keybinds.kdl
              )
            ))
          ]
          (builtins.readFile ./niri/files/keybinds.kdl)
        )
      ]
      (builtins.readFile ./niri/files/config.kdl);
}
