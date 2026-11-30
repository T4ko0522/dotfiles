{
  config,
  lib,
  localPackages,
  pkgs,
  ...
}:
let
  inherit (localPackages) duxFonts inir;
  fonts = import ../../../lib/desktop-shell-fonts.nix;
  settings = lib.recursiveUpdate (builtins.fromJSON (builtins.readFile ./inir/files/config.json)) {
    appearance = {
      theme = "auto";
      typography = {
        mainFont = fonts.interface;
        monospaceFont = fonts.monospace;
        titleFont = fonts.display;
      };
    };
  };
  captureSettingsFile = (pkgs.formats.json { }).generate "inir-capture-settings.json" (
    lib.recursiveUpdate settings {
      regionSelector.savePath = "${config.xdg.userDirs.pictures}/Screenshots";
      screenRecord.savePath = "${config.xdg.userDirs.videos}/Recordings";
    }
  );
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  prepareCaptureConfig = writeZshApplication {
    name = "inir-prepare-capture-config";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.diffutils
      pkgs.jq
    ];
    runtimeEnv.INIR_SETTINGS = toString captureSettingsFile;
    text = builtins.readFile ./inir/files/prepare-config.zsh;
  };
in
{
  home.packages = [
    duxFonts
    inir
  ]
  ++ inir.passthru.deps.fonts;
  fonts.fontconfig.enable = true;

  systemd.user.services.inir-capture = {
    Unit = {
      Description = "iNiR desktop widgets and region capture tools for Dux Shell";
      PartOf = [ "dux-shell.service" ];
      After = [ "niri.service" ];
    };
    Service = {
      Type = "exec";
      ExecStartPre = lib.getExe prepareCaptureConfig;
      ExecStart = "${lib.getExe inir} run --session";
      Environment = [
        "GSETTINGS_BACKEND=memory"
        "QS_DISABLE_POLKIT=1"
        "INIR_COMPANION=1"
      ];
      Restart = "on-failure";
      RestartSec = "2s";
    };
  };
}
