{
  config,
  lib,
  osConfig,
  username,
  ...
}:
let
  cfg = config.services.keyveil;
  systemKeyveil = osConfig.services.keyveil;
  detector = osConfig.programs.yubikey-touch-detector;
  agents = [
    "keyveil-polkit-agent"
  ]
  ++ lib.optional cfg.systemdPasswordAgentSystemWide "keyveil-systemd-agent-system";
in
{
  config = lib.mkIf systemKeyveil.enable {
    services.keyveil = {
      enable = true;
      sudoAskpass = true;
      sudoAlias = true;
      # 専用の gpg-agent で YubiKey 署名を確認するまでは git-gpg を使う。
      pinentry = false;
      gitSigning = false;
      gitAskpass = false;
      sshAskpass = false;
      polkitAgent = true;
      systemdPasswordAgentSystemWide = lib.elem username systemKeyveil.systemdPasswordAgent.users;
      settings = {
        plugins = {
          nh.enable = true;
          age.enable = true;
          pkcs11.enable = true;
          ssh.enable = false;
        };
        touch = {
          openpgp_detector = detector.enable && detector.unixSocket;
          waiting_file = osConfig.security.pam.u2f.settings.authpending_file;
        };
      };
    };

    # personal-skills が廃止された plugins.nh を評価するため、スキル定義ごと上書きする。
    programs.agent-skills.skills.explicit.keyveil-switch = lib.mkForce {
      from = "local";
      inherit (cfg.settings.plugins.nh) enable;
    };

    xdg.configFile."opencode/plugins/keyveil.js".source =
      "${cfg.package}/share/keyveil/integrations/opencode/keyveil.js";

    # keyveild が graphical-session.target の後に起動するため、各エージェントも
    # 同じ順序を明示し、WantedBy が暗黙に追加する逆向きの依存を避ける。
    systemd.user.services = lib.genAttrs agents (_: {
      Unit.After = [ "graphical-session.target" ];
    });
  };
}
