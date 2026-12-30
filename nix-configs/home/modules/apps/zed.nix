{
  config,
  dotfilesPath,
  lib,
  localPackages ? { },
  nibPackages,
  pkgs,
  ...
}:
let
  zedDataDir =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/Application Support/Zed"
    else
      "${config.xdg.dataHome}/zed";
in
{
  fonts.fontconfig.enable = pkgs.stdenv.hostPlatform.isLinux;

  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [ localPackages.lineSeedJp ];

  home.file."${zedDataDir}/extensions/installed/nib".source = nibPackages.zed-extension;

  xdg.configFile."zed".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/nix-configs/home/modules/apps/zed/files";
}
