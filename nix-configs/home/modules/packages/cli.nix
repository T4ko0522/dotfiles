{
  agenixRekey,
  config,
  lib,
  localPackages,
  osConfig,
  pkgs,
  ...
}:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  cloudflareCredentials = osConfig.age.secrets.cloudflare-api-token or null;
  cloudflareCli =
    if cloudflareCredentials == null then
      [ pkgs.cf ]
    else
      map
        (
          name:
          writeZshApplication {
            inherit name;
            text = ''
              credentials=${lib.escapeShellArg cloudflareCredentials.path}
              commandPath=${lib.escapeShellArg (lib.getExe' pkgs.cf name)}
            ''
            + builtins.readFile ./files/cloudflare.zsh;
          }
        )
        [
          "cf"
          "cloudflare"
        ];
in
{
  home.packages =
    with pkgs;
    [
      age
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
    ++ lib.optional (!(config.services.keyveil.settings.plugins.age.enable or false)) age-plugin-yubikey
    ++ cloudflareCli
    ++ lib.optionals stdenv.hostPlatform.isLinux [ localPackages.spotifyCli ];
}
