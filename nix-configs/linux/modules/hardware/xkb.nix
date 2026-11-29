{ keyboardLayout, ... }: {
  services.xserver.xkb = {
    layout = keyboardLayout.xkbLayout;
    model = keyboardLayout.xkbModel;
    options = keyboardLayout.xkbOptions;

    extraLayouts.corne-jp = {
      description = "Japanese layout for Corne with US grave/tilde key";
      languages = [ "jpn" ];
      symbolsFile = ./files/corne-jp.xkb;
    };
  };
}
