{
  config,
  dotfilesPath,
  lib,
  localPackages,
  osConfig,
  pkgs,
  ...
}:
let
  apps = {
    Arto = {
      appId = "arto";
      command = [ "arto" ];
    };
    Brave = {
      appId = "brave-browser";
      command = [ "brave" ];
    };
    Codex = {
      appId = "codex-desktop";
      command = [ "codex-desktop" ];
    };
    "Google Chrome" = {
      appId = "google-chrome";
      command = [ "google-chrome" ];
    };
    LibrePods = {
      appId = "";
      title = "LibrePods";
      command = [ "librepods" ];
    };
    "Proton Pass" = {
      appId = "proton-pass";
      command = [ "proton-pass" ];
    };
    Spotify = {
      appId = "spotify";
      command = [ "spotify" ];
    };
    Steam = {
      appId = "steam";
      command = [ "steam" ];
    };
    Vesktop = {
      appId = "vesktop";
      command = [ "vesktop" ];
    };
    "Wallpaper UI" = {
      appId = "steam_app_431960";
      title = "Wallpaper UI";
      command = [
        "steam"
        "steam://rungameid/431960"
      ];
    };
    WezTerm = {
      appId = "org.wezfurlong.wezterm";
      command = [ "wezterm" ];
    };
    Zed = {
      appId = "dev.zed.Zed";
      command = [
        "zeditor"
        dotfilesPath
      ];
    };
  };
in
{
  programs.vicinae.extensions = [ localPackages.vicinaeExtensions.appPresets ];
  xdg.configFile = {
    "app-presets/config.json".text = builtins.toJSON {
      inherit apps;
      niri = lib.getExe pkgs.niri;
      systemdRun = lib.getExe' pkgs.systemd "systemd-run";
    };
    "app-presets/app-presets.json".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/nix-configs/hosts/${osConfig.networking.hostName}/app-presets.json";
  };
}
