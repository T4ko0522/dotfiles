{ config, ... }:
{
  programs.noctalia = {
    enable = !(config.t4ko.desktopShell.enable or false);
    settings = ./noctalia/config.toml;
  };
}
