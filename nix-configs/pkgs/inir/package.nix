{inirPackage}:
inirPackage.overrideAttrs (old: {
  postFixup =
    (old.postFixup or "")
    + ''
      # The upstream first-run setup copies Niri defaults into XDG_CONFIG_HOME.
      wrapProgram "$out/bin/inir" \
        --set DCONF_PROFILE ${./inir-dconf-profile} \
        --run 'export XDG_CONFIG_HOME="$HOME/.config/inir-session"'

      substituteInPlace "$out/share/applications/inir.desktop" \
        --replace-fail 'Exec=inir service restart' 'Exec=inir run --daemon'
    '';
})
