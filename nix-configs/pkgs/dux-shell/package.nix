{
  duxShellPackage,
  duxTools,
  duxQtImageFormats,
  duxQtMultimedia,
  lib,
  makeWrapper,
  runCommand,
  serpantinumPackage,
  sound-theme-freedesktop,
}:
runCommand "dux-shell-with-serpantinum-equalizer-${duxShellPackage.version}" {
  nativeBuildInputs = [ makeWrapper ];
  inherit duxShellPackage serpantinumPackage;
  inherit duxTools duxQtImageFormats duxQtMultimedia;
  duxRuntimePath = lib.makeBinPath [
    duxTools
    serpantinumPackage
  ];
  equalizerTab = ./equalizer-tab.qml;
  dashPatch = ./dash-registry.patch;
  mediaPatch = ./serpantinum-media.patch;
  wallpaperPatch = ./serpantinum-wallpaper.patch;
  workshopPicker = ./workshop-picker.qml;
  desktopWidgets = ./serpantinum-desktop-widgets.qml;
  desktopWidgetsPatch = ./serpantinum-desktop-widgets.patch;
  normalNotificationSound = "${sound-theme-freedesktop}/share/sounds/freedesktop/stereo/message-new-instant.oga";
  meta = duxShellPackage.meta // {
    mainProgram = "dms";
  };
  passthru = { inherit serpantinumPackage duxTools; };
} (builtins.readFile ./build.sh)
