{ pkgs, ... }:
let
  configFiles = ./fastfetch/files;
  baseConfig = builtins.fromJSON (builtins.readFile (configFiles + "/config.jsonc"));
  mclarenLogo = configFiles + "/mclaren.txt";
  mclarenConfig = baseConfig // {
    logo = {
      type = "file";
      source = "${mclarenLogo}";
      color."1" = "#FF8700";
      padding = baseConfig.logo.padding // {
        top = 0;
      };
    };
  };
in
{
  xdg.configFile."fastfetch".source = pkgs.linkFarm "fastfetch-config" {
    "anime.txt" = configFiles + "/anime.txt";
    "config.jsonc" = configFiles + "/config.jsonc";
    "mclaren.txt" = mclarenLogo;
    "mclaren.jsonc" = pkgs.writeText "fastfetch-mclaren.jsonc" (builtins.toJSON mclarenConfig);
  };
}
