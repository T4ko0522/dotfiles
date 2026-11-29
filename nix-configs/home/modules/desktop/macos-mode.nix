{
  config,
  lib,
  pkgs,
  ...
}:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  cfg = config.t4ko.macMode;
  targets = pkgs.writeText "mac-mode-targets.json" (
    builtins.toJSON (
      map (
        name:
        let
          target = cfg.targets.${name};
          label = config.launchd.agents.${target.agent}.config.Label;
        in
        {
          inherit name label;
          inherit (target) appPath;
          plist = "${config.home.homeDirectory}/Library/LaunchAgents/${label}.plist";
        }
      ) [ "raycast" ]
    )
  );
  command = writeZshApplication {
    name = "mac-mode";
    strict = false;
    runtimeInputs = [
      pkgs.jq
      pkgs.coreutils
      pkgs.flock
    ];
    runtimeEnv = {
      MAC_MODE_DIRECTORY = "${config.xdg.stateHome}/mac-mode";
      MAC_MODE_TARGETS = toString targets;
      MAC_MODE_HELPER = toString ./macos-mode/files/application.js;
    };
    text = builtins.readFile ./macos-mode/files/mac-mode.zsh;
  };
in
{
  options.t4ko.macMode = {
    targets = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            agent = lib.mkOption {
              type = lib.types.str;
              description = "Name of the Home Manager launchd agent for the application.";
            };
            appPath = lib.mkOption {
              type = lib.types.str;
              description = "Absolute path to the application bundle managed by mac-mode.";
            };
          };
        }
      );
      description = "Application-owned launchd agents and app bundles managed by mac-mode.";
    };
    command = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = command;
      description = "Command that reconciles the saved Darwin desktop/server mode.";
    };
  };

  config = {
    home.packages = [ command ];
    launchd.agents.mac-mode = {
      enable = true;
      config = {
        ProgramArguments = [
          (lib.getExe command)
          "reconcile"
        ];
        RunAtLoad = true;
        KeepAlive = false;
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/mac-mode.log";
      };
    };
    home.activation.reconcileMacMode = lib.hm.dag.entryAfter [ "setupLaunchAgents" ] ''
      run ${lib.getExe command} reconcile
    '';
  };
}
