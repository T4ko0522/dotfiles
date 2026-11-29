{ pkgs, ... }:
let
  # OpenRazer はランタイム設定なので、graphical-session ごとに 1 度適用する。
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  razer-config = writeZshApplication {
    name = "razer-config";
    runtimeInputs = [
      pkgs.systemd
      pkgs.jq
      pkgs.coreutils
    ];
    text = builtins.readFile ./razer/files/razer-config.zsh;
  };
in
{
  systemd.user.services.razer-config = {
    Unit = {
      Description = "Apply Razer mouse DPI and polling rate via OpenRazer";
      After = [ "openrazer-daemon.service" ];
      Wants = [ "openrazer-daemon.service" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${razer-config}/bin/razer-config";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
