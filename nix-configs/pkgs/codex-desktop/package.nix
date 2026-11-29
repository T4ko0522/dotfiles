{
  basePackage,
  pkgs,
}:
let
  appDir = "${basePackage}/opt/codex-desktop";
  patchBrowserCache = pkgs.writeScript "codex-desktop-patch-browser-cache" (
    "#!${pkgs.zsh}/bin/zsh -f\n"
    +
      pkgs.lib.replaceStrings
        [ "@appDir@" "@gnugrep@" "@coreutils@" "@findutils@" ]
        [ appDir (toString pkgs.gnugrep) (toString pkgs.coreutils) (toString pkgs.findutils) ]
        (builtins.readFile ./patch-browser-cache.zsh)
  );
  fixDesktopFile = pkgs.writeText "codex-desktop-fix-desktop-file.zsh" (
    pkgs.lib.replaceStrings
      [ "@basePackage@" "@gnugrep@" "@gnused@" ]
      [ (toString basePackage) (toString pkgs.gnugrep) (toString pkgs.gnused) ]
      (builtins.readFile ./fix-desktop-file.zsh)
  );
  launcher = pkgs.writeScript "codex-desktop" ''
    #!${pkgs.zsh}/bin/zsh -f
    ${patchBrowserCache}
    exec ${basePackage}/bin/codex-desktop "$@"
  '';
in
pkgs.symlinkJoin {
  name = "${basePackage.name}-browser-cache-fix";
  paths = [ basePackage ];

  postBuild = ''
    rm -f "$out/bin/codex-desktop"
    ln -s ${launcher} "$out/bin/codex-desktop"

    mkdir -p "$out/libexec"
    ln -s ${patchBrowserCache} "$out/libexec/codex-desktop-patch-browser-cache"

    ${pkgs.zsh}/bin/zsh -fe ${fixDesktopFile}
  '';

  inherit (basePackage) meta;
}
