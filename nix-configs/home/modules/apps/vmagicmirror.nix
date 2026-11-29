{
  config,
  lib,
  pkgs,
  ...
}: let
  writeZshApplication = import ../../../lib/write-zsh-application.nix {inherit pkgs;};
  wine = pkgs.wineWow64Packages.stable;
  prefix = "${config.home.homeDirectory}/.local/share/vmagicmirror/prefix";
  executable = "${prefix}/drive_c/VMagicMirror/VMagicMirror.exe";
  vmagicmirror = writeZshApplication {
    name = "vmagicmirror";
    strict = false;
    text =
      ''
        vmagicmirror_executable=${lib.escapeShellArg executable}
        vmagicmirror_wine=${lib.escapeShellArg "${wine}/bin/wine"}
        export WINEPREFIX=${lib.escapeShellArg prefix}
      ''
      + builtins.readFile ./vmagicmirror/files/launch.zsh;
  };
in {
  home.packages = [vmagicmirror];

  xdg.desktopEntries.vmagicmirror = {
    name = "VMagicMirror";
    genericName = "Virtual Avatar";
    comment = "Virtual motion capture application";
    exec = "${vmagicmirror}/bin/vmagicmirror";
    icon = "B7DC_VMagicMirror.0";
    terminal = false;
    categories = ["Game"];
  };
}
