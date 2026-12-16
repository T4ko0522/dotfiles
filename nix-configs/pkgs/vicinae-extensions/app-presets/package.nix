{ lib, mkVicinaeExtension }:
mkVicinaeExtension {
  name = "app-presets";
  pname = "vicinae-extension-app-presets";
  version = "1.0.0";
  src = lib.cleanSourceWith {
    src = ./.;
    filter = path: type: builtins.baseNameOf path != "node_modules" && lib.cleanSourceFilter path type;
  };
}
