{
  config,
  dotfilesPath,
  handy,
  lib,
  localPackages,
  pkgs,
  ...
}:
let
  files = "${dotfilesPath}/nix-configs/home/modules/apps/handy/files";
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  handyPackage = handy.packages.${pkgs.stdenv.hostPlatform.system}.handy;
  # Steam は起動ごとに AppID の後ろに PID を付けた scope を作る。
  gameScope = "/sys/fs/cgroup/user.slice/user-%U.slice/user@%U.service/app.slice/app-steam-app3513350-*.scope";
  pauseHandy = writeZshApplication {
    name = "pause-handy";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.systemd
    ];
    text = builtins.readFile ./handy/files/pause-handy.zsh;
  };
  handyPaste = writeZshApplication {
    name = "handy-paste";
    runtimeInputs = [
      pkgs.nodejs-slim
      localPackages.sudachiRs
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
  systemd.user = {
    paths.pause-handy = {
      Unit.PartOf = [ "graphical-session.target" ];
      Path.PathExistsGlob = gameScope;
      Install.WantedBy = [ "graphical-session.target" ];
    };

    services = {
      handy = {
        Unit = {
          Description = "Handy speech recognition";
          PartOf = [ "graphical-session.target" ];
          After = [ "niri.service" ];
          ConditionPathExistsGlob = "!${gameScope}";
        };
        # Handy 内蔵の自動起動では録音オーバーレイに必要な Nix ラッパーを経由しない。
        Service.ExecStart = "${handyPackage}/bin/handy --start-hidden";
        Install.WantedBy = [ "graphical-session.target" ];
      };

      pause-handy = {
        Unit = {
          Description = "Pause Handy while Wuthering Waves is running";
          PartOf = [ "graphical-session.target" ];
        };
        Service.ExecStart = "${lib.getExe pauseHandy} ${gameScope}";
      };
    };
  };

  home.file.".local/bin/handy-paste".source = lib.getExe handyPaste;
  xdg.dataFile."com.pais.handy/settings_store.json".source =
    config.lib.file.mkOutOfStoreSymlink "${files}/settings-store.json";
}
