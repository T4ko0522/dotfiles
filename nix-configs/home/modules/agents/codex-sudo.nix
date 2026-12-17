{ pkgs, lib, ... }:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  appId = "dev.t4ko.codex-sudo";
  runner = writeZshApplication {
    name = "codex-sudo-terminal";
    runtimeInputs = [ pkgs.coreutils ];
    text = builtins.readFile ./files/codex/sudo-terminal.zsh;
  };
in
{
  t4ko.quickShell.popupAppIds = [ appId ];

  home.packages = [
    (writeZshApplication {
      name = "codex-sudo";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.ghostty
      ];
      runtimeEnv = {
        CODEX_SUDO_APP_ID = appId;
        CODEX_SUDO_GHOSTTY_CONFIG = "${../desktop/quick-shell/files/ghostty.conf}";
        CODEX_SUDO_RUNNER = lib.getExe' runner "codex-sudo-terminal";
      };
      text = builtins.readFile ./files/codex/sudo.zsh;
    })
  ];
}
