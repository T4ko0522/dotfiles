{
  agenixRekey,
  lib,
  localPackages,
  pkgs,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      age
      age-plugin-yubikey
      bat
      btop
      caddy
      cloudflared
      delta
      difftastic
      diffnav
      doggo
      dust
      eza
      gcc
      gh
      ghq
      gnumake
      gping
      gtop
      git-secrets
      just
      lsd
      ripgrep
      unzip
    ]
    ++ [ agenixRekey ]
    ++ [ localPackages.cfCli ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [ localPackages.spotifyCli ];
}
