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
  desktopShellEnabled = config.t4ko.desktopShell.enable or false;
  settings = lib.recursiveUpdate (builtins.fromJSON (builtins.readFile ./inir/files/config.json)) {
    appearance = {
      typography = {
        mainFont = fonts.interface;
        monospaceFont = fonts.monospace;
        titleFont = fonts.display;
      };
    }
    // lib.optionalAttrs desktopShellEnabled { theme = "auto"; };
  };
  settingsFile = (pkgs.formats.json { }).generate "inir-settings.json" (
    lib.recursiveUpdate settings {
      regionSelector.savePath = "${config.xdg.userDirs.pictures}/Screenshots";
      screenRecord.savePath = "${config.xdg.userDirs.videos}/Recordings";
    }
  );
  captureSettingsFile = (pkgs.formats.json { }).generate "inir-capture-settings.json" (
    lib.recursiveUpdate settings {
      enabledPanels = [
        "iiBackground"
        "iiRecordingOsd"
        "iiRegionSelector"
      ];
      knownPanels = [ ];
      modules = {
        background = true;
        bar = false;
        dock = false;
        lock = false;
        notificationPopup = false;
        polkit = false;
        regionSelector = true;
        verticalBar = false;
      };
      regionSelector.savePath = "${config.xdg.userDirs.pictures}/Screenshots";
      screenRecord.savePath = "${config.xdg.userDirs.videos}/Recordings";
    }
  );
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  prepareConfig = writeZshApplication {
    name = "inir-prepare-config";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.diffutils
      pkgs.jq
    ];
    runtimeEnv.INIR_SETTINGS = toString settingsFile;
    text = builtins.readFile ./inir/files/prepare-config.zsh;
  };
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

  systemd.user.services.inir = {
    Unit = {
      Description = "iNiR notifications, desktop widgets and capture tools";
      PartOf = [ "niri.service" ] ++ lib.optional desktopShellEnabled "classic-desktop.target";
      After = [ "niri.service" ];
      Conflicts = lib.optional desktopShellEnabled "inir-capture.service";
    };
    Service = {
      Type = "dbus";
      BusName = "org.freedesktop.Notifications";
      ExecStartPre = lib.getExe prepareConfig;
      ExecStart = "${lib.getExe inir} run --session";
      Environment = [
        "GSETTINGS_BACKEND=memory"
        "QS_DISABLE_POLKIT=1"
      ];
      Restart = "on-failure";
      RestartSec = "2s";
      TimeoutStartSec = "15s";
    };
    Install.WantedBy = [
      (if desktopShellEnabled then "classic-desktop.target" else "niri.service")
    ];
  };

  systemd.user.services.inir-capture = lib.mkIf desktopShellEnabled {
    Unit = {
      Description = "iNiR desktop widgets and region capture tools for Dux Shell";
      PartOf = [ "dux-shell.service" ];
      After = [ "niri.service" ];
      Conflicts = [ "inir.service" ];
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
