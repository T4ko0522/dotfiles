{
  duxShellPackage,
  duxTools,
  duxQtMultimedia,
  lib,
  makeWrapper,
  runCommand,
  serpantinumPackage,
}:
runCommand "dux-shell-with-serpantinum-equalizer-${duxShellPackage.version}" {
  nativeBuildInputs = [ makeWrapper ];
  inherit duxShellPackage serpantinumPackage;
  inherit duxTools duxQtMultimedia;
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
  meta = duxShellPackage.meta // {
    mainProgram = "dms";
  };
  passthru = { inherit serpantinumPackage duxTools; };
} (builtins.readFile ./build.sh)
