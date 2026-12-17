{ config, lib, ... }:
{
  imports = [
    ./base.nix
    ../modules/hardware/kernel.nix
    ../modules/hardware/qmk.nix
    ../modules/hardware/xkb.nix
    ../modules/hardware/yubikey.nix
    ../modules/services/bluetooth.nix
    ../modules/services/docker.nix
    ../modules/services/networkmanager.nix
    ../modules/services/removable-storage.nix
    ../modules/services/tailscale.nix
    ../modules/desktop/audio.nix
    ../modules/desktop/fonts.nix
    ../modules/desktop/input-method.nix
    ../modules/desktop/lockscreen.nix
    ../modules/desktop/niri.nix
    ../modules/desktop/portal.nix
    ../modules/desktop/sddm.nix
  ];

  hardware.i2c.enable = true;
  services.upower.enable = lib.mkDefault true;
  services.power-profiles-daemon.enable = lib.mkIf (!config.services.tuned.enable) (
    lib.mkDefault true
  );
}
