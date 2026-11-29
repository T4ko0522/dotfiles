{
  inirPackage,
  material-symbols,
  writeText,
}:
let
  fontConfig = writeText "inir-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <include>/etc/fonts/fonts.conf</include>
      <dir>${material-symbols}/share/fonts</dir>
    </fontconfig>
  '';
in
inirPackage.overrideAttrs (old: {
  postFixup = (old.postFixup or "") + ''
    # The upstream first-run setup copies Niri defaults into XDG_CONFIG_HOME.
    wrapProgram "$out/bin/inir" \
      --set DCONF_PROFILE ${./inir-dconf-profile} \
      --set-default FONTCONFIG_FILE ${fontConfig} \
      --run 'export XDG_CONFIG_HOME="$HOME/.config/inir-session"'

    substituteInPlace "$out/share/applications/inir.desktop" \
      --replace-fail 'Exec=inir service restart' 'Exec=inir run --daemon'
  '';
})
