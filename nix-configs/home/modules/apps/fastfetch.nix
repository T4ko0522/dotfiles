{ pkgs, ... }:
let
  configFiles = ./fastfetch/files;
  baseConfig = builtins.fromJSON (builtins.readFile (configFiles + "/config.jsonc"));
  defaultConfig = baseConfig // {
    logo = baseConfig.logo // {
      type = "builtin";
    };
  };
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
    "default.jsonc" = pkgs.writeText "fastfetch-default.jsonc" (builtins.toJSON defaultConfig);
    "mclaren.txt" = mclarenLogo;
    "mclaren.jsonc" = pkgs.writeText "fastfetch-mclaren.jsonc" (builtins.toJSON mclarenConfig);
  };
}
