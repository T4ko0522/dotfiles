{
  llm-agents,
  pkgs,
  ...
}:
{
  programs.opencode = {
    enable = true;
    package = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.opencode;
    context = ./files/opencode/AGENTS.md;
    settings = builtins.fromJSON (builtins.readFile ./files/opencode/opencode.json);
  };
}
