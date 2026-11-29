{
  config,
  homeDirectory,
  lib,
  localPackages,
  pkgs,
  ...
}:
let
  launcher = import ../../../lib/launcher-preferences.nix { inherit homeDirectory; };
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  extensions = localPackages.vicinaeExtensions;
  wallpaperPresetScripts = lib.mapAttrs' (
    presetName: _:
    let
      name = "wallpaper-${builtins.hashString "sha256" presetName}.sh";
      script = writeZshApplication {
        inherit name;
        strict = false;
        text =
          lib.replaceStrings
            [ "@presetTitle@" "@presetName@" "@presetCommand@" ]
            [ presetName (lib.escapeShellArg presetName) (lib.getExe config.t4ko.wallpaper.presetCommand) ]
            (builtins.readFile ./vicinae/files/wallpaper-preset.zsh);
      };
    in
    lib.nameValuePair "vicinae/scripts/${name}" {
      source = lib.getExe' script name;
    }
  ) config.t4ko.wallpaper.presets;
in
{
  programs.vicinae = {
    enable = true;
    extensions = [
      extensions.chromiumBookmarks
      extensions.firefox
      extensions.ghq
      extensions.processManager
      extensions.qrcodeGenerator
      extensions.raySo
    ];
    systemd = {
      enable = true;
      autoStart = true;
    };
    settings = {
      # ルート検索でファイルも表示する (file search)
      search_files_in_root = launcher.searchFilesInRoot;

      providers = {
        "@konojunya/ghq" = {
          preferences.GHQ_ROOT_PATH = launcher.ghqRootPath;
        };

        # クリップボード履歴の監視を有効化 (clipboard history)
        clipboard = {
          preferences = launcher.clipboard;
        };
      };
    };
  };

  xdg.dataFile = wallpaperPresetScripts;
}
