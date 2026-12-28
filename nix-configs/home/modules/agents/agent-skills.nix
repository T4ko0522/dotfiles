{
  config,
  lib,
  personal-skills,
  pkgs,
  ...
}:
{
  imports = [ personal-skills.homeManagerModules.default ];

  home.activation.prepareAgentSkillsTargets =
    lib.hm.dag.entryBetween [ "agent-skills" ] [ "writeBoundary" ]
      ''
        if ${lib.getExe pkgs.zsh} -f ${./files/prepare-agent-skills-targets.zsh} \
          "${config.home.homeDirectory}/.agents/skills" \
          "''${CLAUDE_CONFIG_DIR:-${config.home.homeDirectory}/.claude}/skills" \
          "''${CODEX_HOME:-${config.home.homeDirectory}/.codex}/skills" \
          ${lib.escapeShellArg config.programs.agent-skills.targets.opencode.dest}; then
          export AGENT_SKILLS_FORCE=1
        fi
      '';

  programs.agent-skills.targets = {
    agents.enable = true;
    claude.enable = true;
    codex.enable = true;
    opencode = {
      enable = true;
      dest = "${config.xdg.configHome}/opencode/skills";
    };
  };
}
