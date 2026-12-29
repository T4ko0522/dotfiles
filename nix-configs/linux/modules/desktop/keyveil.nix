{ username, ... }:
let
  waitingFile = "/run/keyveil/pam-u2f-authpending";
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
      ssh.enable = false;
    };

    # システム全体のパスワード要求に回答・取消できるユーザーを限定する。
    systemdPasswordAgent.users = [ username ];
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
