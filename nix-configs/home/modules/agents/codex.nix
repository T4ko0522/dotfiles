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
    ".codex/rules".source = ./files/codex/rules;
  };
}
