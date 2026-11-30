{ pkgs, ... }:
let
  bookmarkSettings = {
    "browser.toolbars.bookmarks.visibility" = "always";
    "zen.migration.bookmarks-as-pinned-folders" = false;
    "zen.view.use-single-toolbar" = false;
  };
in
{
  imports = [
    ./containers.nix
    ./extensions.nix
    ./wallet.nix
  ];

  home.packages = [ pkgs.firefox-sync-client ];

  programs.zen-browser = {
    enable = true;
    policies.ManagedBookmarks = import ./bookmarks.nix;

    profiles = {
      default = {
        id = 0;
        isDefault = true;
        search = import ./search.nix;
        settings = import ./settings.nix // bookmarkSettings;
      };
      wallet.settings = bookmarkSettings;
    };
  };
}
