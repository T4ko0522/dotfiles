{pkgs}: {
  name,
  text,
  runtimeInputs ? [],
  runtimeEnv ? {},
  strict ? true,
}: let
  inherit (pkgs) lib;
in
  pkgs.writeTextFile {
    inherit name;
    executable = true;
    destination = "/bin/${name}";
    text =
      "#!${lib.getExe pkgs.zsh} -f\n"
      + lib.optionalString strict "setopt ERR_EXIT NO_UNSET PIPE_FAIL\n"
      + lib.optionalString (runtimeInputs != []) ''
        export PATH=${lib.escapeShellArg (lib.makeBinPath runtimeInputs)}"''${PATH:+:$PATH}"
      ''
      + lib.concatMapAttrsStringSep "" (key: value:
        if builtins.isList value
        then "typeset -a ${key}=(${lib.escapeShellArgs value})\n"
        else "export ${lib.toShellVar key value}\n")
      runtimeEnv
      + text;
    checkPhase = ''
      ${lib.getExe pkgs.buildPackages.zsh} -fn "$target"
    '';
  }
