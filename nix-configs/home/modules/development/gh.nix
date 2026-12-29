{
  config,
  dotfilesPath,
  lib,
  pkgs,
  ...
}:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  agePlugin =
    if config.services.keyveil.settings.plugins.age.enable or false then
      "${config.services.keyveil.package}/libexec/keyveil/plugins/age"
    else
      pkgs.age-plugin-yubikey;
  ghPrivileged = writeZshApplication {
    name = "gh-privileged";
    text = ''
      gh=${lib.getExe pkgs.gh}
      age=${lib.getExe pkgs.age}
      pluginBin=${agePlugin}/bin
      identities=${lib.escapeShellArg "${dotfilesPath}/keys/yubikey-identities.txt"}
      encryptedToken=${../../../../secrets/github-token.age}
    ''
    + builtins.readFile ./files/gh-privileged.zsh;
  };
  ghWrapper = writeZshApplication {
    name = "gh";
    text = ''
      gh=${lib.getExe pkgs.gh}
      privileged=${lib.getExe' ghPrivileged "gh-privileged"}
      tee=${lib.getExe' pkgs.coreutils "tee"}
      grep=${lib.getExe pkgs.gnugrep}
    ''
    + builtins.readFile ./files/gh.zsh;
  };
  # gh 本体の補完と man ページも残す。
  githubCli = pkgs.symlinkJoin {
    name = "github-cli";
    paths = [
      ghWrapper
      ghPrivileged
      pkgs.gh
    ];
  };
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
  home.packages = [
    githubCli
    ghAuthSetup
  ];
}
