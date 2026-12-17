{ pkgs, ... }:
{
  programs.gpg = {
    enable = true;
    publicKeys = [ { source = ./files/git-signing-public.asc; } ];
    # age-plugin-yubikey と同じ PC/SC 経由でカードに接続する。
    scdaemonSettings.disable-ccid = true;
  };

  services.gpg-agent = {
    enable = true;
    pinentry.package =
      if pkgs.stdenv.hostPlatform.isDarwin then pkgs.pinentry_mac else pkgs.pinentry-qt;
  };
}
