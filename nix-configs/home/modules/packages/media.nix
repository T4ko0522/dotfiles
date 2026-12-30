{ pkgs, ... }:
{
  home.packages = with pkgs; [
    audacity
    blender
    ffmpeg
    gimp
    imv
    librepods
    librsvg
    mpv
    obs-studio
    yt-dlp
    zoom-us
  ];
}
