{
  config,
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../../linux/profiles/workstation.nix
    ../../linux/modules/hardware/lanzaboote.nix
    ../../linux/modules/hardware/limine-lanzaboote.nix
    ../../linux/modules/hardware/nvidia.nix
    ../../linux/profiles/gaming.nix
    ../../linux/profiles/vr.nix
  ];

  networking.hostName = "desktop";
  system.stateVersion = "26.05";

  boot.loader.efi.canTouchEfiVariables = true;

  fileSystems."/run/media/t4ko/data" = {
    device = "/dev/disk/by-uuid/772806aa-3316-463b-9f01-c576e482ff8c";
    fsType = "ext4";
    options = [
      "nofail"
      "nodev"
      "nosuid"
    ];
  };

  services.hardware.openrgb = {
    enable = true;
    motherboard = "intel";
  };

  # The upstream service only exposes the port, so set the bind address to loopback here.
  systemd.services.openrgb.serviceConfig.ExecStart = lib.mkForce (
    lib.escapeShellArgs [
      (lib.getExe config.services.hardware.openrgb.package)
      "--server"
      "--server-host"
      "127.0.0.1"
      "--server-port"
      (toString config.services.hardware.openrgb.server.port)
    ]
  );
}
