{ pkgs, localPackages, ... }: {
  xdg.dataFile."Steam/compatibilitytools.d/dwproton".source = localPackages.dwproton;

  home.packages = with pkgs; [
    (prismlauncher.override {
      jdks = [
        jdk25
        jdk21
        jdk17
        jdk8
      ];
    })
    alcom
    unityhub
    osu-lazer-bin
    polychromatic
    protonup-qt
    vrcx
    wineWow64Packages.stable
    winetricks
  ];
}
