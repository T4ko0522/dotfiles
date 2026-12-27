{
  imports = [
    ../../home/profiles/linux.nix
    ../../home/modules/desktop/galleria-case-lighting.nix
    ../../home/modules/desktop/keyveil.nix
  ];

  services.keyveil.settings.overlay.output = "HDMI-A-1";

  programs.cargo = {
    enable = true;
    # Cargo 本体は rustup で管理する。
    package = null;
    settings.build.jobs = 4;
  };

  t4ko = {
    desktopShell = {
      monitoredGpuPciIds = [ "10de:2786" ]; # GeForce RTX 4070
      serpantinumWidgetLayouts = {
        DP-1 = ./serpantinum-widgets/dp-1.json;
        DP-2 = ../../home/modules/desktop/dux-shell/files/visualizer-layout.json;
      };
    };

    wallpaper.perMonitorScaling = {
      DP-1 = "fill";
      DP-2 = "fill";
      HDMI-A-1 = "fill";
    };

    niri.monitors = {
      "DP-1" = {
        mode = "1920x1080@60.000";
        position = {
          x = 3840;
          y = -840;
        };
        transform = "270";
      };
      "DP-2" = {
        focusAtStartup = true;
        mode = "1920x1080@360.000";
        position = {
          x = 0;
          y = 0;
        };
      };
      "HDMI-A-1" = {
        mode = "1920x1080@60.000";
        position = {
          x = 1920;
          y = 0;
        };
      };
    };
  };
}
