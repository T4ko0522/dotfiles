{
  config,
  lib,
  pkgs,
  ...
}:
let
  baseSettings = builtins.fromJSON (builtins.readFile ./files/claude/claude-settings-base.json);
  notificationHooks = builtins.fromJSON (
    builtins.readFile ./files/claude/claude-settings-nixos-hooks.json
  );
  settings = pkgs.writeText "claude-settings.json" (
    builtins.toJSON (
      baseSettings // lib.optionalAttrs config.t4ko.claude.notifications.enable notificationHooks
    )
  );
  keyveilHooks = "${config.services.keyveil.package}/share/keyveil/integrations/claude/settings.json";
in
{
  options.t4ko.claude.notifications.enable = lib.mkEnableOption "Claude Code desktop notifications";

  config.home.file = {
    ".claude/CLAUDE.md".source = ./files/claude/CLAUDE.md;
    ".claude/agents".source = ./files/claude/agents;
    ".claude/claude-icon.svg".source = ./files/claude/claude-icon.svg;
    ".claude/settings.json".source =
      if config.services.keyveil.enable or false then
        pkgs.runCommandLocal "claude-settings.json" { } ''
          ${lib.getExe pkgs.jq} -s '.[0] * .[1]' ${settings} ${keyveilHooks} > "$out"
        ''
      else
        settings;
    ".claude/statusline.sh" = {
      source = ./files/claude/executable_statusline.sh;
      executable = true;
    };
    ".claude/claude-notify-hook.sh" = lib.mkIf config.t4ko.claude.notifications.enable {
      source = ./files/claude/claude-notify-hook.sh;
      executable = true;
    };
  };
}
