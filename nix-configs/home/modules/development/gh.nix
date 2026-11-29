{
  lib,
  pkgs,
  ...
}: let
  writeZshApplication = import ../../../lib/write-zsh-application.nix {inherit pkgs;};
  scopes = [
    "repo"
    "read:org"
    "gist"
    "project"
    "workflow"
    "admin:ssh_signing_key"
    # write:packages は取得も許可し、GitHub の表示では read:packages が省略される。
    "write:packages"
    "admin:public_key"
  ];
  ghAuthSetup = writeZshApplication {
    name = "gh-auth-setup";
    runtimeInputs = [pkgs.gh];
    text =
      ''
        scopes=${lib.escapeShellArg (lib.concatStringsSep "," scopes)}
        required_scopes=(${lib.escapeShellArgs scopes})
      ''
      + builtins.readFile ./files/gh-auth-setup.zsh;
  };
in {
  home.packages = [ghAuthSetup];
}
