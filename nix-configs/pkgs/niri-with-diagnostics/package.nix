{ pkgs }:
let
  writeZshApplication = import ../../lib/write-zsh-application.nix { inherit pkgs; };
  niriSessionDiagnostic = writeZshApplication {
    name = "niri-session-diagnostic";
    strict = false;
    runtimeEnv = {
      NIRI_SESSION = "${pkgs.niri}/bin/niri-session";
      SYSTEMD_CAT = "${pkgs.systemd}/bin/systemd-cat";
    };
    text = builtins.readFile ./files/niri-session-diagnostic.zsh;
  };
in
pkgs.symlinkJoin {
  name = "niri-with-session-diagnostics-${pkgs.niri.version}";
  paths = [ pkgs.niri ];
  passthru.providedSessions = pkgs.niri.passthru.providedSessions;
  postBuild = ''
    rm "$out/bin/niri-session"
    ln -s ${pkgs.lib.getExe niriSessionDiagnostic} "$out/bin/niri-session"
  '';
}
