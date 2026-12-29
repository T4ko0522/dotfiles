{
  config,
  lib,
  pkgs,
  ...
}:
let
  configTemplate = pkgs.writeText "config.toml" (
    builtins.replaceStrings [ "/home/t4ko" ] [ config.home.homeDirectory ] (
      builtins.readFile ./files/codex/config.toml
    )
  );
  keyveil = config.services.keyveil or null;
  enableSwitch = keyveil != null && keyveil.enable && (keyveil.settings.plugins.nh.enable or false);
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  # prefix_rule は後続の引数を制限できないため、実行内容を専用コマンドに固定する。
  keyveilSwitch = writeZshApplication {
    name = "codex-keyveil-switch";
    runtimeEnv.KEYVEIL_NH = "${keyveil.package}/libexec/keyveil/plugins/nh/bin/nh";
    text = builtins.readFile ./files/codex/keyveil-switch.zsh;
  };
  switchRule =
    lib.replaceStrings [ "@switch@" ] [ (lib.getExe' keyveilSwitch "codex-keyveil-switch") ]
      (builtins.readFile ./files/codex/rules/keyveil-switch.rules);
in
{
  home.activation.seedCodexConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${lib.getExe pkgs.zsh} -f ${./files/codex/seed-config.zsh} \
      ${lib.escapeShellArg "${config.home.homeDirectory}/.codex"} \
      ${lib.escapeShellArg (toString configTemplate)}
  '';

  home.file = {
    ".codex/AGENTS.md".source = ./files/codex/AGENTS.md;
    ".codex/agents".source = ./files/codex/agents;
    ".codex/rules".source = pkgs.linkFarm "codex-rules" (
      {
        "safety.rules" = ./files/codex/rules/safety.rules;
      }
      // lib.optionalAttrs enableSwitch {
        "keyveil-switch.rules" = pkgs.writeText "keyveil-switch.rules" switchRule;
      }
    );
  };
}
