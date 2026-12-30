{ localPackages, ... }: {
  programs.codexDesktopLinux = {
    enable = true;
    package = localPackages.codexDesktop;
  };
}
