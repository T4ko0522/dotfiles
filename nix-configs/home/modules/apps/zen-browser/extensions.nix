{ config, pkgs, ... }:

let
  zen = config.programs.zen-browser;
  profile = zen.profiles.default;
  newTabOverrideId = "newtaboverride@agenedia.com";
  newTabOverrideXpi = pkgs.fetchurl {
    url = "https://addons.mozilla.org/firefox/downloads/file/4907726/new_tab_override-19.0.0.xpi";
    hash = "sha256-7Ep//+k5gtZG9Cdf21aIal42Tr3mXYFyhO1/QnVouDw=";
  };
in
{
  programs.zen-browser = {
    policies."3rdparty".Extensions.${newTabOverrideId} = {
      type = "custom_url";
      url = "https://www.google.com/";
    };

    profiles.default.settings = {
      "extensions.autoDisableScopes" = 0;
      "zen.urlbar.replace-newtab" = false;
    };
  };

  home.file."${zen.profilesPath}/${profile.path}/extensions/${newTabOverrideId}.xpi".source =
    newTabOverrideXpi;
}
