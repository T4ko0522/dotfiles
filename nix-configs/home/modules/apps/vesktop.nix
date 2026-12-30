{
  config,
  lib,
  nixcordContext,
  pkgs,
  ...
}:
let
  settingsPath = "${config.programs.nixcord.vesktop.configDir}/settings/settings.json";
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  prepareSettings = writeZshApplication {
    name = "prepare-vesktop-settings";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    text = builtins.readFile ./vesktop/files/prepare-settings.zsh;
  };
in
{
  # Vesktop 自身が書き戻すため、Nixcord のストアへのリンクを実ファイルに置き換える。
  home.file.${settingsPath}.enable = false;
  home.activation.vesktopSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${lib.getExe prepareSettings} ${nixcordContext.files.settings.vesktopSettingsFile} ${lib.escapeShellArg settingsPath}
  '';

  programs.nixcord = {
    enable = true;
    discord.enable = false;
    vesktop.enable = true;
    # Nixcord 版は Bun の依存ハッシュが CI と実機で異なる。
    # nixpkgs 版には package.json が含まれるため、Nixcord による再ビルドも不要。
    vencord.package = pkgs.vencord // {
      installsPackageJson = true;
    };

    config.plugins = {
      accountPanelServerProfile.enable = true;
      alwaysAnimate.enable = true;
      alwaysTrust.enable = true;
      betterGifPicker.enable = true;
      betterRoleContext.enable = true;
      crashHandler.enable = true;
      gameActivityToggle.enable = true;
      memberCount.enable = true;
      messageLogger.enable = true;
      noF1.enable = true;
      noMosaic.enable = true;
      noTrack.enable = true;
      permissionsViewer.enable = true;
      showHiddenChannels.enable = true;
      showHiddenThings.enable = true;
      webKeybinds.enable = true;
      webScreenShareFixes.enable = true;
    };
  };
}
