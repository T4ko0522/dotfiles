{
  fetchurl,
  inirPackage,
  material-symbols,
  writeText,
}:
let
  inirWithMissionCenter = inirPackage.override (
    { pkgs, ... }:
    {
      pkgs = pkgs // {
        mission-center = pkgs.mission-center.overrideAttrs (old: {
          # Magpie looks for nvtop in OUT_DIR/../../native. Cargo now puts the crate
          # name above the build hash, so the old path triggers a sandboxed download.
          postPatch =
            pkgs.lib.replaceString "debug/build/native/nvtop-src"
              "debug/build/magpie-platform-linux/native/nvtop-src"
              old.postPatch;
        });
      };
    }
  );
  material = fetchurl {
    url = "https://github.com/snowarch/inir-hub/releases/download/packages/ii-2.36.2.tar.gz";
    hash = "sha256-Oz0bNPsgI4En70Oaimlyd1cWX62Nq/GPqgiVOgNS3hk=";
  };
  fontConfig = writeText "inir-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <include>/etc/fonts/fonts.conf</include>
      <dir>${material-symbols}/share/fonts</dir>
    </fontconfig>
  '';
in
inirWithMissionCenter.overrideAttrs (old: {
  postInstall = (old.postInstall or "") + ''
    mkdir -p "$payload/modules/ii"
    tar -xzf ${material} -C "$payload/modules/ii"

    # Home Manager supplies the initial settings. Keep the existing wallpaper on first launch.
    substituteInPlace "$payload/shell.qml" \
      --replace-fail '        FirstRunExperience.load();' ""

    # wf-recorder 0.6 removed -t (--force-yuv). The recorder already selects the output pixel format.
    substituteInPlace "$payload/scripts/videos/record.sh" \
      --replace-fail '        -t' ""

    # The region toolbar uses the configured recording audio source.
    substituteInPlace "$payload/modules/shared/regionSelector/OptionsToolbar.qml" \
      --replace-fail 'RegionSelection.SnipAction.Record,' 'RegionSelection.SnipAction.RecordWithSound,'

    # Do not start swayidle just for the after-resume hook when idle handling is disabled.
    substituteInPlace "$payload/services/Idle.qml" \
      --replace-fail 'if (inhibit) return' \
        'if (inhibit || (screenOffTimeout <= 0 && lockTimeout <= 0 && suspendTimeout <= 0)) return'

    # Companion sessions leave notifications and wallpaper to the desktop shell.
    substituteInPlace "$payload/services/Notifications.qml" \
      --replace-fail 'active: !Config.isSettingsProcess' \
        'active: !Config.isSettingsProcess && Quickshell.env("INIR_COMPANION") !== "1"'
    patch -d "$payload" -p1 < ${./desktop-widgets.patch}

    # Keep settings.ini in iNiR's private XDG config directory. Home Manager owns the session-wide files.
    substituteInPlace "$payload/scripts/colors/apply-gtk-theme.sh" \
      --replace-fail '$HOME/.config/gtk-3.0/settings.ini' '$XDG_CONFIG_HOME/gtk-3.0/settings.ini' \
      --replace-fail '$HOME/.config/gtk-4.0/settings.ini' '$XDG_CONFIG_HOME/gtk-4.0/settings.ini'
    substituteInPlace "$payload/services/IconThemeService.qml" \
      --replace-fail '$2/.config/$d/settings.ini' '$2/$d/settings.ini' \
      --replace-fail 'Directories.homePath, gtkSettingsProc.themeName' 'Directories.configPath, gtkSettingsProc.themeName'
  '';

  postFixup = (old.postFixup or "") + ''
    # The bundled runtime skips upstream's first-run installer and its Niri defaults.
    wrapProgram "$out/bin/inir" \
      --set INIR_RUNTIME_DIR "$out/share/quickshell/inir" \
      --set DCONF_PROFILE ${./inir-dconf-profile} \
      --set-default FONTCONFIG_FILE ${fontConfig} \
      --run 'export XDG_CONFIG_HOME="$HOME/.config/inir-session"'

    substituteInPlace "$out/share/applications/inir.desktop" \
      --replace-fail 'Exec=inir service restart' 'Exec=systemctl --user restart inir.service'
  '';
})
