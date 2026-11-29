{
  homeDirectory,
  lib,
  pkgs,
  ...
}:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  launcher = import ../../../lib/launcher-preferences.nix { inherit homeDirectory; };
  extensions = [
    {
      name = "Browser Bookmarks";
      id = "raycast/browser-bookmarks";
    }
    {
      name = "Mozilla Firefox";
      id = "crisboarna/mozilla-firefox";
    }
    {
      name = "ghq";
      id = "konojunya/ghq";
    }
    {
      name = "Kill Process";
      id = "rolandleth/kill-process";
    }
    {
      name = "QR Code Generator";
      id = "Melvynx/qrcode-generator";
    }
    {
      name = "ray.so";
      id = "garrett/ray-so";
    }
  ];
  raycastSetup = writeZshApplication {
    name = "raycast-setup";
    text = ''
      extension_names=(${lib.escapeShellArgs (map (extension: extension.name) extensions)})
      extension_urls=(${
        lib.escapeShellArgs (
          map (extension: "raycast://extensions/${extension.id}?source=webstore") extensions
        )
      })
      ghq_root_path=${lib.escapeShellArg launcher.ghqRootPath}
      search_files_in_root=${lib.escapeShellArg (lib.boolToString launcher.searchFilesInRoot)}
      clipboard_monitoring=${lib.escapeShellArg (lib.boolToString launcher.clipboard.monitoring)}
    ''
    + builtins.readFile ./raycast/files/setup.zsh;
  };
in
{
  home.packages = [ raycastSetup ];

  t4ko.macMode.targets.raycast = {
    agent = "raycast";
    appPath = "/Applications/Raycast.app";
  };

  launchd.agents.raycast = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/open"
        "-W"
        "-a"
        "/Applications/Raycast.app"
      ];
      RunAtLoad = false;
      KeepAlive = false;
      ProcessType = "Interactive";
    };
  };

  # A migration plan, not Raycast's private preferences/database format.
  xdg.configFile."raycast/vicinae-migration.json".text = builtins.toJSON {
    inherit extensions;
    preferences = launcher;
    builtInCommands = [
      "file-search"
      "clipboard-history"
      "calculator"
    ];
    ghqEditor = "Zed";
    excluded = [
      "systemd"
      "wallpaper-presets"
      "niri"
      "wayland"
    ];
  };
}
