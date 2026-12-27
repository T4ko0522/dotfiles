{
  config,
  lib,
  pkgs,
  ...
}:
let
  pending = "/var/lib/fstrim/pending";
in
{
  config.systemd = lib.mkIf config.services.fstrim.enable {
    # Persistent=true records when the weekly timer fires, even if shutdown interrupts TRIM.
    services.fstrim = {
      restartIfChanged = false;
      serviceConfig = {
        StateDirectory = "fstrim";
        ExecStartPre = "${pkgs.coreutils}/bin/touch ${pending}";
        ExecStartPost = "${pkgs.coreutils}/bin/rm -f ${pending}";
      };
    };

    timers.fstrim-retry = {
      wantedBy = [ "timers.target" ];
      timerConfig.OnBootSec = "5min";
    };

    services.fstrim-retry = {
      description = "Retry unfinished TRIM after boot";
      unitConfig.ConditionPathExists = pending;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${config.systemd.package}/bin/systemctl --no-block start fstrim.service";
      };
    };
  };
}
