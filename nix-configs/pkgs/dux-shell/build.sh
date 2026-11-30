mkdir -p "$out/bin" "$out/share/quickshell/dms"
cp -rs "$duxShellPackage/share/." "$out/share/"
find "$out/share" -type d -exec chmod u+w {} +
shellDir="$out/share/quickshell/dms"
serpDir="$shellDir/Modules/DDash/Serpantinum"
cp -rs "$serpantinumPackage/share/serpantinum/quickshell" "$serpDir"
find "$serpDir" -type d -exec chmod u+w {} +

# Work on copied files so patch never follows a symlink into an upstream store path.
for file in Main.qml media/MusicPopup.qml media/MusicBottomHeader.qml singletons/system/Caching.qml singletons/audio/Spectrum.qml singletons/theme/ThemeBackend.qml singletons/theme/Wallpaper.qml wallpaper/WallpaperPicker.qml widgets/WidgetLoader.qml widgets/faces/github/GithubFace.qml; do
  cp --remove-destination "$serpDir/$file" "$TMPDIR/$(basename "$file")"
  rm "$serpDir/$file"
  cp "$TMPDIR/$(basename "$file")" "$serpDir/$file"
  chmod u+w "$serpDir/$file"
done
cp "$shellDir/Modules/DDash/DashRegistry.qml" "$TMPDIR/DashRegistry.qml"
rm "$shellDir/Modules/DDash/DashRegistry.qml"
cp "$TMPDIR/DashRegistry.qml" "$shellDir/Modules/DDash/DashRegistry.qml"
chmod u+w "$shellDir/Modules/DDash/DashRegistry.qml"
patch -d "$shellDir" -p1 < "$dashPatch"
patch -d "$serpDir" -p1 < "$mediaPatch"
patch -d "$serpDir" -p1 < "$wallpaperPatch"
patch -d "$serpDir" -p1 < "$desktopWidgetsPatch"
cp "$equalizerTab" "$shellDir/Modules/DDash/equalizer-tab.qml"
cp "$workshopPicker" "$serpDir/workshop-picker.qml"
cp "$desktopWidgets" "$serpDir/serpantinum-desktop-widgets.qml"

# The embedded panel and audio processor share the user's ordinary XDG state.
substituteInPlace "$serpDir/singletons/system/Caching.qml" \
  --replace-fail 'Quickshell.env("SERPANTINUM_DIR") || ""' "\"$serpantinumPackage/share/serpantinum\"" \
  --replace-fail 'Quickshell.env("QS_DIR") || ""' "\"$serpantinumPackage/share/serpantinum/quickshell\""
substituteInPlace "$serpDir/singletons/audio/Spectrum.qml" \
  --replace-fail '["serpantinum-audio", "visualizer"' "[\"$serpantinumPackage/bin/serpantinum-audio\", \"visualizer\""
# Dux owns these IPC targets when the components share one QML engine.
substituteInPlace "$serpDir/singletons/theme/ThemeBackend.qml" \
  --replace-fail 'target: "theme"' 'target: "serpantinum-media-theme"'
substituteInPlace "$serpDir/singletons/theme/Wallpaper.qml" \
  --replace-fail 'target: "wallpaper"' 'target: "serpantinum-media-wallpaper"'

# Keep the same sound iNiR uses for normal notifications.
audioPlayers="$shellDir/Services/AudioSoundPlayers.qml"
cp "$audioPlayers" "$TMPDIR/AudioSoundPlayers.qml"
rm "$audioPlayers"
install -m 0644 "$TMPDIR/AudioSoundPlayers.qml" "$audioPlayers"
test -s "$normalNotificationSound"
substituteInPlace "$audioPlayers" \
  --replace-fail 'id: normalNotificationPlayer' "id: normalNotificationPlayer
        source: \"file://$normalNotificationSound\""

for name in message message-new-instant; do
  ln -sfn "$serpantinumPackage/share/serpantinum/assets/sounds/notifications/Botanica.wav" \
    "$shellDir/assets/sounds/freedesktop/$name.wav"
done
makeWrapper "$duxShellPackage/bin/dms" "$out/bin/dms" \
  --add-flags "--config $shellDir" \
  --prefix PATH : "$duxRuntimePath"
makeWrapper "$duxTools/bin/qs" "$out/bin/serpantinum-wallpaper-picker" \
  --add-flags "-p $serpDir/workshop-picker.qml --no-duplicate" \
  --prefix PATH : "$duxRuntimePath" \
  --prefix QT_PLUGIN_PATH : "$duxQtImageFormats/lib/qt-6/plugins" \
  --prefix QML_IMPORT_PATH : "$duxQtMultimedia/lib/qt-6/qml"
makeWrapper "$duxTools/bin/qs" "$out/bin/serpantinum-desktop-widgets" \
  --add-flags "-p $serpDir/serpantinum-desktop-widgets.qml" \
  --prefix PATH : "$duxRuntimePath"
