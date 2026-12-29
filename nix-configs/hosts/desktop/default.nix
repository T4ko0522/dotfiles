{
  config,
  lib,
  pkgs,
  username,
  ...
}:
{
  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    ../../linux/profiles/workstation.nix
    ../../linux/modules/desktop/keyveil.nix
    ../../linux/modules/hardware/lanzaboote.nix
    ../../linux/modules/hardware/limine-lanzaboote.nix
    ../../linux/modules/hardware/nvidia.nix
    ../../linux/modules/services/fstrim.nix
    ../../linux/profiles/gaming.nix
    ../../linux/profiles/vr.nix
  ];

  networking.hostName = "desktop";
  system.stateVersion = "26.05";

  # Keyveil の認可サービスは対象ユーザーの固定 UID を必要とする。
  users.users.${username}.uid = 1000;

  nix.settings = {
    max-jobs = 2;
    cores = 4;
  };

  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # niri が動く session.slice を oomd の終了対象に含めない。
  systemd.user.slices.app.sliceConfig = {
    ManagedOOMSwap = "kill";
    ManagedOOMMemoryPressure = "kill";
    ManagedOOMMemoryPressureLimit = "40%";
    ManagedOOMMemoryPressureDurationSec = "10s";
  };

  security.pam = {
    services.sudo.u2f = {
      enable = true;
      control = "sufficient";
    };
    u2f.settings = {
      # 登録情報は desktop 上で root が管理する。
      authfile = "/etc/sudo-u2f-mappings";
      origin = "pam://desktop-sudo";
      cue = true;
      userpresence = 1;
      pinverification = 0;
      userverification = 0;
    };
  };

  age.secrets = {
    cloudflare-api-token = {
      owner = username;
      rekeyFile = ../../../secrets/cloudflare-api-token.age;
    };
    cloudflare-r2-credentials = {
      owner = username;
      rekeyFile = ../../../secrets/cloudflare-r2-credentials.age;
    };
    openai-api-key = {
      owner = username;
      rekeyFile = ../../../secrets/openai-api-key.age;
    };
  };

  boot.loader.efi.canTouchEfiVariables = true;

  services.udev.extraRules =
    builtins.replaceStrings [ "@amixer@" ] [ (lib.getExe' pkgs.alsa-utils "amixer") ]
      (builtins.readFile ./files/rear-line-out.rules);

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
