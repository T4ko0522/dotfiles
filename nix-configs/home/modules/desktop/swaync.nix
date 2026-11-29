{config, ...}: let
  paletteCss = config.t4ko.desktop.paletteCss;
in {
  xdg.configFile."swaync/config.json".text = builtins.toJSON {
    positionX = "right";
    positionY = "top";
    layer = "overlay";
    control-center-layer = "top";
    layer-shell = true;
    cssPriority = "application";
    control-center-margin-top = 10;
    control-center-margin-bottom = 10;
    control-center-margin-right = 10;
    control-center-margin-left = 10;
    notification-icon-size = 48;
    notification-body-image-height = 160;
    notification-body-image-width = 260;
    timeout = 8;
    timeout-low = 4;
    timeout-critical = 12;
    fit-to-screen = true;
    keyboard-shortcuts = true;
    image-visibility = "when-available";
    transition-time = 300;
    hide-on-clear = false;
    hide-on-action = true;
    script-fail-notify = true;
    widgets = [
      "title"
      "dnd"
      "notifications"
    ];
    widget-config = {
      title = {
        text = "Notifications";
        clear-all-button = true;
        button-text = "Clear";
      };
      dnd.text = "Do not disturb";
    };
  };

  xdg.configFile."swaync/style.css".text =
    ''@import url("${paletteCss}");''
    + "\n"
    + builtins.readFile ./swaync/files/style.css;
}
