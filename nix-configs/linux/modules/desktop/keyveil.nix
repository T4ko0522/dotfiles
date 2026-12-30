{
  config,
  pkgs,
  username,
  ...
}:
let
  waitingFile = "/run/keyveil/pam-u2f-authpending";
  gpgHome = config.users.users.keyveil-gpg.home;
  signingKey = ../../../home/modules/development/files/git-signing-public.asc;
in
{
  services.keyveil = {
    enable = true;
    sudoBroker = {
      enable = true;
      user = username;
    };
    credentialBroker = {
      user = username;
      sudo.enable = true;
      openpgp.enable = true;
      git.enable = false;
      ssh.enable = true;
    };

    # システム全体のパスワード要求に回答・取消できるユーザーを限定する。
    systemdPasswordAgent.users = [ username ];
  };

  # 専用 UID はログインセッションの PC/SC 認可も公開鍵リングも引き継がない。
  security.polkit.extraConfig = builtins.readFile ./files/keyveil-pcsc.rules;
  systemd.services.keyveil-gpg-agent.serviceConfig = {
    BindReadOnlyPaths = [ "${./files/keyveil-scdaemon.conf}:${gpgHome}/scdaemon.conf" ];
    ExecStartPost = "${pkgs.gnupg}/bin/gpg --no-options --homedir ${gpgHome} --batch --no-autostart --quiet --import ${signingKey}";
  };

  programs.yubikey-touch-detector = {
    enable = true;
    libnotify = false;
    unixSocket = true;
  };

  # UID はホストが割り当てる。PAM が初めて開く前に監視ユーザーの所有で作成する。
  security.pam.u2f.settings.authpending_file = waitingFile;
  systemd.tmpfiles.settings.keyveil."${waitingFile}".f = {
    user = username;
    mode = "0600";
  };
}
