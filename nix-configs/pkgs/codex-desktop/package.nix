{
  basePackage,
  pkgs,
}:
let
  inherit (pkgs) lib;
  writeZshApplication = import ../../lib/write-zsh-application.nix { inherit pkgs; };
  appDir = "${basePackage}/opt/codex-desktop";
  patchBrowserCache = writeZshApplication {
    name = "codex-desktop-patch-browser-cache";
    strict = false;
    text =
      lib.replaceStrings
        [ "@appDir@" "@gnugrep@" "@coreutils@" "@findutils@" ]
        [ appDir (toString pkgs.gnugrep) (toString pkgs.coreutils) (toString pkgs.findutils) ]
        (builtins.readFile ./patch-browser-cache.zsh);
  };
  fixDesktopFile = pkgs.writeText "codex-desktop-fix-desktop-file.zsh" (
    lib.replaceStrings
      [ "@basePackage@" "@gnugrep@" "@gnused@" ]
      [ (toString basePackage) (toString pkgs.gnugrep) (toString pkgs.gnused) ]
      (builtins.readFile ./fix-desktop-file.zsh)
  );
  launcher = writeZshApplication {
    name = "codex-desktop";
    strict = false;
    text =
      lib.replaceStrings
        [ "@patchBrowserCache@" "@baseExecutable@" ]
        [ (lib.getExe patchBrowserCache) "${basePackage}/bin/codex-desktop" ]
        (builtins.readFile ./launcher.zsh);
  };
in
pkgs.symlinkJoin {
  name = "${basePackage.name}-browser-cache-fix";
  paths = [ basePackage ];

  postBuild = ''
    rm -f "$out/bin/codex-desktop"
    ln -s ${lib.getExe launcher} "$out/bin/codex-desktop"

    mkdir -p "$out/libexec"
    ln -s ${lib.getExe patchBrowserCache} "$out/libexec/codex-desktop-patch-browser-cache"

    ${pkgs.zsh}/bin/zsh -fe ${fixDesktopFile}
  '';

  inherit (basePackage) meta;
}
