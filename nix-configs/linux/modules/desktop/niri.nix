{ pkgs, ... }:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  niriSessionDiagnostic = writeZshApplication {
    name = "niri-session-diagnostic";
    strict = false;
    runtimeEnv = {
      NIRI_SESSION = "${pkgs.niri}/bin/niri-session";
      SYSTEMD_CAT = "${pkgs.systemd}/bin/systemd-cat";
    };
    text = builtins.readFile ./niri/files/niri-session-diagnostic.zsh;
  };
  niriWithDiagnostics = pkgs.symlinkJoin {
    name = "niri-with-session-diagnostics-${pkgs.niri.version}";
    paths = [ pkgs.niri ];
    passthru.providedSessions = pkgs.niri.passthru.providedSessions;
    postBuild = ''
      rm "$out/bin/niri-session"
      ln -s ${pkgs.lib.getExe niriSessionDiagnostic} "$out/bin/niri-session"
    '';
  };
in
{
  programs.niri = {
    enable = true;
    package = niriWithDiagnostics;
  };
  programs.dconf.enable = true;
  security.polkit.enable = true;
  hardware.graphics.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
  };
}
