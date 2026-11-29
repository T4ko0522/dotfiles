{
  config,
  lib,
  ...
}:
{
  programs.naniTranslateLinux.enable = true;
  t4ko.niri.popup.autoClose.nani.appIdPattern = lib.removeSuffix "\n" (
    builtins.readFile ./nani-translate/files/app-id.regex
  );

  xdg = {
    mimeApps.defaultApplications."x-scheme-handler/naniapp" = "nani.desktop";

    configFile."niri/nani-translate.kdl".text =
      lib.replaceStrings [ "@popupctl@" ] [ "${config.t4ko.niri.popup.package}/bin/niri-popupctl" ]
        (builtins.readFile ./nani-translate/files/nani-translate.kdl);

    configFile."niri/config.kdl".text = lib.mkAfter (
      lib.replaceStrings [ "@config-home@" ] [ config.xdg.configHome ] (
        builtins.readFile ./nani-translate/files/include.kdl
      )
    );
  };
}
