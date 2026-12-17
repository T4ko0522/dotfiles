{
  lib,
  pkgs,
  ...
}:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  scopes = [
    "repo"
    "read:org"
    "gist"
    "project"
    "workflow"
  ];
  ghAuthSetup = writeZshApplication {
    name = "gh-auth-setup";
    runtimeInputs = [ pkgs.gh ];
    text = ''
      required_scopes=(${lib.escapeShellArgs scopes})
    ''
    + builtins.readFile ./files/gh-auth-setup.zsh;
  };
in
{
  home.packages = [ ghAuthSetup ];
}
