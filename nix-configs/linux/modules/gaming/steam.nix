{ protonPackages, ... }: {
  programs.steam = {
    enable = true;
    extraCompatPackages = [
      protonPackages.proton-ge-bin
      protonPackages.dwproton-bin
      protonPackages.proton-rtsp-bin
      protonPackages.proton-cachyos-bin
    ];
  };

  hardware.graphics.enable32Bit = true;
}
