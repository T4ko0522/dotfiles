{ pkgs, ... }: {
  services.udev.packages = with pkgs; [
    qmk-udev-rules
  ];

  services.udev.extraRules = builtins.readFile ./files/corne-vial.rules;
}
