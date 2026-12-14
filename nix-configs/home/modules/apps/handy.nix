{
  config,
  dotfilesPath,
  lib,
  pkgs,
  ...
}:
let
  files = "${dotfilesPath}/nix-configs/home/modules/apps/handy/files";
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  handyPaste = writeZshApplication {
    name = "handy-paste";
    runtimeInputs = [
      pkgs.nodejs-slim
      pkgs.sudachi-rs
      pkgs.wtype
    ];
    runtimeEnv = {
      HANDY_CORRECTIONS = "${files}/corrections.json";
      HANDY_DICTIONARY = "${files}/dictionary.json";
      HANDY_REPLACE = ./handy/files/replace.mjs;
    };
    text = builtins.readFile ./handy/files/handy-paste.zsh;
  };
in
{
  home.file.".local/bin/handy-paste".source = lib.getExe handyPaste;
  xdg.dataFile."com.pais.handy/settings_store.json".source =
    config.lib.file.mkOutOfStoreSymlink "${files}/settings-store.json";
}
