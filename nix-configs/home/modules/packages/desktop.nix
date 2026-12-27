{
  handy,
  localPackages,
  pkgs,
  ...
}:
{
  home.sessionVariables.PROTON_PASS_LINUX_KEYRING = "dbus";

  home.packages = with pkgs; [
    baobab
    brave
    fuzzel
    google-chrome
    ghostty
    handy.packages.${pkgs.stdenv.hostPlatform.system}.handy
    nautilus
    pavucontrol
    playerctl
    proton-pass
    proton-pass-cli
    localPackages.protonVpn
    pulseaudio
    qt6Packages.fcitx5-configtool
    rclone
    rustdesk-flutter
    spotify
    swaybg
    swayidle
    vial
    wezterm
    zed-editor
  ];
}
