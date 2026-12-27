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
    "keyveil-systemd-agent"
  ]
  ++ lib.optional cfg.systemdPasswordAgentSystemWide "keyveil-systemd-agent-system";
in
{
  config = lib.mkIf systemKeyveil.enable {
    services.keyveil = {
      enable = true;
      sudoAskpass = true;
      sudoAlias = true;
      pinentry = true;
      gitSigning = true;
      gitAskpass = true;
      sshAskpass = true;
      polkitAgent = true;
      systemdPasswordAgent = true;
      systemdPasswordAgentSystemWide = lib.elem username systemKeyveil.systemdPasswordAgent.users;
      plugins = {
        nh.enable = true;
        age.enable = true;
        pkcs11.enable = true;
      };
      settings.touch = {
        openpgp_detector = detector.enable && detector.unixSocket;
        waiting_file = osConfig.security.pam.u2f.settings.authpending_file;
      };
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
