{
  config,
  lib,
  pkgs,
  ...
}:
let
  zen = config.programs.zen-browser;
  inherit (zen.profiles) wallet;
  writeZshApplication = import ../../../../lib/write-zsh-application.nix { inherit pkgs; };
  metamask = pkgs.fetchurl {
    url = "https://addons.mozilla.org/firefox/downloads/file/5293437/ether_metamask-13.57.0.0.xpi";
    hash = "sha256-uxiFaBE3Ho2rME6oIYpwG9UN/FyrLUXowRmSlX/YuJw=";
  };
  launcher = writeZshApplication {
    name = "zen-wallet";
    text = ''
      exec ${lib.escapeShellArg (lib.getExe zen.finalPackage)} -P ${lib.escapeShellArg wallet.name} "$@"
    '';
  };
in
{
  programs.zen-browser.profiles.wallet = {
    id = 1;
    isDefault = false;

    settings = {
      "extensions.autoDisableScopes" = 0;
      "identity.fxaccounts.enabled" = false;
      "signon.rememberSignons" = false;
      "signon.autofillForms" = false;
      "browser.startup.homepage" = "about:blank";
      "browser.startup.page" = 0;
      "browser.newtabpage.enabled" = false;
      "zen.urlbar.replace-newtab" = false;
      "zen.welcome-screen.seen" = true;
    };

    bookmarks = {
      force = true;
      settings = [
        {
          name = "Wallet";
          toolbar = true;
          bookmarks = [
            {
              name = "Uniswap";
              url = "https://app.uniswap.org/";
            }
            {
              name = "Aave";
              url = "https://app.aave.com/";
            }
            {
              name = "Safe";
              url = "https://app.safe.global/";
            }
            {
              name = "ENS";
              url = "https://app.ens.domains/";
            }
            {
              name = "OpenSea";
              url = "https://opensea.io/";
            }
            {
              name = "Revoke.cash";
              url = "https://revoke.cash/";
            }
          ];
        }
      ];
    };
  };

  # Home Manager forces collisions in extensions.packages. Only manage MetaMask's XPI.
  home.file."${zen.profilesPath}/${wallet.path}/extensions/webextension@metamask.io.xpi".source =
    metamask;

  home.packages = [ launcher ];

  xdg.desktopEntries.zen-wallet = {
    name = "Zen Wallet";
    exec = lib.getExe launcher;
    icon = "zen-browser";
    terminal = false;
    categories = [ "Network" ];
  };
}
