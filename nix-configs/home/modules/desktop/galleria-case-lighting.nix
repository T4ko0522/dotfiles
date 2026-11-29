{ pkgs, ... }:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  device = "ASUS PRIME B760M-AJ D4";
  zoneSize = "60";
  normalColor = "00BFFF";
  caseLightingCommand = writeZshApplication {
    name = "galleria-case-lighting";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.openrgb
    ];
    runtimeEnv = {
      CASE_LIGHTING_DEVICE = device;
      CASE_LIGHTING_ZONE_SIZE = zoneSize;
      CASE_LIGHTING_COLOR = normalColor;
    };
    text = builtins.readFile ./galleria-case-lighting/files/galleria-case-lighting.zsh;
  };
in
{
  t4ko.ecoMode.lightingCommand = caseLightingCommand;

  home.packages = [ caseLightingCommand ];
}
