{ vesktopPackage, ... }:
{
  programs.nixcord = {
    enable = true;
    discord.enable = false;
    vesktop = {
      enable = true;
      package = vesktopPackage;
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
      permissionsViewer.enable = true;
      showHiddenChannels.enable = true;
      showHiddenThings.enable = true;
      webKeybinds.enable = true;
      webScreenShareFixes.enable = true;
    };
  };
}
