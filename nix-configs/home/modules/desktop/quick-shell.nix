{
  lib,
  pkgs,
  ...
}:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  appId = "dev.t4ko.quickshell";
  sessionName = "quick-shell";
  ghosttyConfig = ./quick-shell/files/ghostty.conf;
  starshipConfig = ./quick-shell/files/starship.toml;

  quickShellSession = writeZshApplication {
    name = "quick-shell-session";
    runtimeInputs = with pkgs; [
      tmux
      zsh
    ];
    runtimeEnv = {
      QUICK_SHELL_SESSION = sessionName;
      QUICK_SHELL_STARSHIP_CONFIG = toString starshipConfig;
    };
    text = builtins.readFile ./quick-shell/files/quick-shell-session.zsh;
  };

  quickShellWezterm = writeZshApplication {
    name = "quick-shell-wezterm";
    runtimeInputs = with pkgs; [
      coreutils
      tmux
      wezterm
    ];
    runtimeEnv.QUICK_SHELL_SESSION = sessionName;
    text = builtins.readFile ./quick-shell/files/quick-shell-wezterm.zsh;
  };

  quickShellModF = writeZshApplication {
    name = "quick-shell-mod-f";
    runtimeInputs = with pkgs; [
      jq
      niri
      tmux
    ];
    runtimeEnv = {
      QUICK_SHELL_APP_ID = appId;
      QUICK_SHELL_SESSION = sessionName;
      QUICK_SHELL_WEZTERM = lib.getExe quickShellWezterm;
    };
    text = builtins.readFile ./quick-shell/files/quick-shell-mod-f.zsh;
  };

  quickShell = writeZshApplication {
    name = "quick-shell";
    runtimeInputs = with pkgs; [
      ghostty
      jq
      niri
    ];
    runtimeEnv = {
      QUICK_SHELL_APP_ID = appId;
      QUICK_SHELL_GHOSTTY_CONFIG = "${ghosttyConfig}";
      QUICK_SHELL_SESSION_COMMAND = lib.getExe quickShellSession;
    };
    text = builtins.readFile ./quick-shell/files/quick-shell.zsh;
  };
in
{
  options.t4ko.quickShell = {
    popupAppIds = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      internal = true;
      description = "Wayland app IDs sharing the Quick Shell floating window rule.";
    };

    command = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      internal = true;
      description = "Command used by niri to toggle Quick Shell.";
    };

    modFCommand = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      internal = true;
      description = "Command used by niri for the Quick Shell-aware Mod+F binding.";
    };
  };

  config = {
    t4ko.quickShell = {
      popupAppIds = [ appId ];
      command = quickShell;
      modFCommand = quickShellModF;
    };

    home.packages = [
      quickShell
      quickShellWezterm
    ];
  };
}
