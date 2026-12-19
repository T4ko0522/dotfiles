{
  duxShellPackage,
  duxTools,
  duxQtImageFormats,
  duxQtMultimedia,
  lib,
  makeWrapper,
  runCommand,
  serpantinumPackage,
}:
runCommand "dux-shell-with-serpantinum-equalizer-${duxShellPackage.version}" {
  nativeBuildInputs = [ makeWrapper ];
  inherit duxShellPackage serpantinumPackage;
  inherit duxTools duxQtImageFormats duxQtMultimedia;
  duxRuntimePath = lib.makeBinPath [
    duxTools
    serpantinumPackage
  ];
  mediaPatch = ./serpantinum-media.patch;
  wallpaperPatch = ./serpantinum-wallpaper.patch;
  workshopPicker = ./workshop-picker.qml;
  desktopWidgets = ./serpantinum-desktop-widgets.qml;
  desktopWidgetsPatch = ./serpantinum-desktop-widgets.patch;
  notificationSoundPatch = ./notification-sound.patch;
  meta = duxShellPackage.meta // {
    mainProgram = "dms";
  };
  passthru = { inherit serpantinumPackage duxTools; };
} (builtins.readFile ./build.sh)
