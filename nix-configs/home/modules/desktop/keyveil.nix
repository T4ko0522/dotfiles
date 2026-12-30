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
  keyveil = lib.getExe cfg.package;
  preToolUse = "${cfg.package.src}/integrations/opencode/pre-tool-use.js";
  agents = [
    "keyveil-polkit-agent"
    "keyveil-keyring"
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
      # 未登録のリポジトリと接続先を含む通常の Git HTTPS・SSH は切り替えない。
      gitAskpass = false;
      sshAskpass = false;
      polkitAgent = true;
      gnomeKeyring = true;
      claudePreToolUse = true;
      installSkill = true;
      systemdPasswordAgentSystemWide = lib.elem username systemKeyveil.systemdPasswordAgent.users;
      settings = {
        agent_sudo.mcp = true;
        # タッチ待ち・抜き忘れの通知タイマーは秒数を省略すると無効になる。
        notifications = {
          desktop = false;
          sound = false;
          speech = false;
        };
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

    programs = {
      # personal-skills が廃止された plugins.nh を評価するため、スキル定義ごと上書きする。
      agent-skills.skills.explicit.keyveil-switch = lib.mkForce {
        from = "local";
        inherit (cfg.settings.plugins.nh) enable;
      };

      claude-code.settings.hooks =
        lib.genAttrs
          [
            "SessionStart"
            "PostModelSwitch"
            "SessionEnd"
          ]
          (_: [
            {
              hooks = [
                {
                  type = "command";
                  command = "${keyveil} claude-hook";
                }
              ];
            }
          ]);

      opencode.settings.mcp.keyveil = {
        type = "local";
        command = [
          keyveil
          "mcp"
        ];
      };
    };

    home.file.".codex/hooks.json".text = builtins.toJSON {
      hooks.PreToolUse = [
        {
          matcher = "Bash";
          hooks = [
            {
              type = "command";
              command = "${keyveil} pre-tool-use codex";
            }
          ];
        }
      ];
    };

    xdg.configFile = {
      "opencode/plugins/keyveil.js".source =
        "${cfg.package}/share/keyveil/integrations/opencode/keyveil.js";
      "opencode/plugins/keyveil-pre-tool-use.js".text =
        lib.replaceStrings [ "__KEYVEIL_EXECUTABLE__" ] [ keyveil ]
          (builtins.readFile preToolUse);
    };

    # keyveild が graphical-session.target の後に起動するため、各エージェントも
    # 同じ順序を明示し、WantedBy が暗黙に追加する逆向きの依存を避ける。
    systemd.user.services = lib.genAttrs agents (_: {
      Unit.After = [ "graphical-session.target" ];
    });
  };
}
