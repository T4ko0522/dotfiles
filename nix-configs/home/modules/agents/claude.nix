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
  settings =
    baseSettings // lib.optionalAttrs config.t4ko.claude.notifications.enable notificationHooks;
  keyveilEnabled = config.services.keyveil.enable or false;
in
{
  options.t4ko.claude.notifications.enable = lib.mkEnableOption "Claude Code desktop notifications";

  # Keyveil の PreToolUse は Home Manager が管理する設定に追記される。
  config.programs.claude-code = lib.mkIf keyveilEnabled {
    enable = true;
    package = null;
    inherit settings;
  };

  config.home.file = {
    ".claude/CLAUDE.md".source = ./files/claude/CLAUDE.md;
    ".claude/agents".source = ./files/claude/agents;
    ".claude/claude-icon.svg".source = ./files/claude/claude-icon.svg;
    ".claude/settings.json" = lib.mkIf (!keyveilEnabled) {
      source = pkgs.writeText "claude-settings.json" (builtins.toJSON settings);
    };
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
