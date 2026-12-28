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
  paletteFile = config.t4ko.wallpaper.themePaletteFile or null;
  renderTheme = writeZshApplication {
    name = "vicinae-wallpaper-theme";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    runtimeEnv = {
      WALLPAPER_PALETTE = paletteFile;
      VICINAE_THEME_DIR = "${config.xdg.dataHome}/vicinae/themes";
    };
    text = builtins.readFile ./vicinae/files/wallpaper-theme.zsh;
  };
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
    package = localPackages.vicinae;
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
      theme = lib.mkIf (paletteFile != null) {
        dark.name = "wallpaper-dark";
        light.name = "wallpaper-light";
      };

      # ルート検索でファイルも表示する (file search)
      search_files_in_root = launcher.searchFilesInRoot;

      providers = {
        files.preferences = {
          indexingPaths = [ homeDirectory ];
          # ブラウザや Steam の内部データ、エージェントの実行記録を監視しない。
          excludedIndexingPaths = [
            config.xdg.cacheHome
            config.xdg.configHome
            config.xdg.dataHome
            config.xdg.stateHome
            "${homeDirectory}/.codex/sessions"
            "${homeDirectory}/.codex/log"
            "${homeDirectory}/.codex/tmp"
          ];
        };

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

  systemd.user = lib.mkIf (paletteFile != null) {
    services.vicinae-wallpaper-theme = {
      Unit = {
        Description = "Update the Vicinae themes from the desktop wallpaper";
        Before = [ "vicinae.service" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe renderTheme;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
    paths.vicinae-wallpaper-theme = {
      Unit = {
        Description = "Watch the wallpaper palette for Vicinae";
        PartOf = [ "graphical-session.target" ];
      };
      Path.PathChanged = paletteFile;
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };

  xdg.dataFile = wallpaperPresetScripts;
}
