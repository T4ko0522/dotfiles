{
  imports = [ ../../home/profiles/linux.nix ];

  t4ko = {
    desktopShell.serpantinumWidgetLayouts.HDMI-A-1 = ../../home/modules/desktop/dux-shell/files/visualizer-layout.json;

    niri.monitors = {
      "eDP-1" = { };
      "eDP-2" = {
        mode = "1920x1080@165.016";
        position = {
          x = 0;
          y = 0;
        };
      };
      "HDMI-A-1" = {
        focusAtStartup = true;
        mode = "1920x1080@60.000";
        position = {
          x = 1920;
          y = 0;
        };
      };
    };

    wallpaper.perMonitorScaling = {
      eDP-2 = "fill";
      HDMI-A-1 = "fill";
    };
  };
}
