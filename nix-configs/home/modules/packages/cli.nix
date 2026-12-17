{
  agenixRekey,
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
      [ localPackages.cfCli ]
    else
      map
        (
          name:
          writeZshApplication {
            inherit name;
            text = ''
              credentials=${lib.escapeShellArg cloudflareCredentials.path}
              commandPath=${lib.escapeShellArg (lib.getExe' localPackages.cfCli name)}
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
    ++ cloudflareCli
    ++ lib.optionals stdenv.hostPlatform.isLinux [ localPackages.spotifyCli ];
}
