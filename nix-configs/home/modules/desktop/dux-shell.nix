{
  config,
  lib,
  localPackages,
  pkgs,
  ...
}:
let
  cfg = config.t4ko.desktopShell;
  fonts = import ../../../lib/desktop-shell-fonts.nix;
  inherit (localPackages)
    codexbar
    duxShell
    duxTools
    serpantinum
    ;
  noctalia = config.programs.noctalia.package;
  pensoDock = config.t4ko.pensoDock.package;
  monitors = config.t4ko.niri.monitors;
  portraitOutputs = lib.attrNames (
    lib.filterAttrs (
      _: monitor:
      lib.elem monitor.transform [
        "90"
        "270"
        "flipped-90"
        "flipped-270"
      ]
    ) monitors
  );
  wideOutputs = lib.subtractLists portraitOutputs (lib.attrNames monitors);
  settings = builtins.fromJSON (builtins.readFile ./dux-shell/files/settings.json);
  lockscreenFile = ./dux-shell/files/lockscreen.json;
  lockscreen = builtins.fromJSON (builtins.readFile lockscreenFile);
  baseBar = builtins.head settings.barConfigs;
  settingsFile = (pkgs.formats.json { }).generate "dux-shell-settings.json" (
    settings
    // {
      fontFamily = fonts.interface;
      monoFontFamily = fonts.monospace;
      displayFontFamily = fonts.display;
      currentThemeName = "dynamic";
      lockScreenWallpaperPath = "${../../../assets/wallpapers/white-plaine-nix.png}";
      inherit (lockscreen) lockScreenWidgetInstances;
      barConfigs =
        lib.optional (wideOutputs != [ ] || portraitOutputs == [ ]) (
          baseBar
          // {
            screenPreferences = if wideOutputs == [ ] then [ "all" ] else wideOutputs;
          }
        )
        ++ lib.optional (portraitOutputs != [ ]) (
          baseBar
          // {
            id = "portrait";
            name = "Portrait Bar";
            screenPreferences = portraitOutputs;
            iconScale = 0.85;
            spacing = 3;
            rightWidgets = map (
              widget:
              if builtins.isAttrs widget && widget.id == "systemTray" then
                widget // { trayMaxVisibleItems = 2; }
              else
                widget
            ) baseBar.rightWidgets;
          }
        );
    }
  );
  serpantinumSettings = (pkgs.formats.json { }).generate "serpantinum-settings.json" (
    lib.recursiveUpdate
      (builtins.fromJSON (builtins.readFile ./dux-shell/files/serpantinum-settings.json))
      {
        theme.fontFamily = fonts.interface;
      }
  );
  serpantinumWidgetLayouts = pkgs.linkFarm "serpantinum-widget-layouts" (
    lib.mapAttrsToList (name: path: { inherit name path; }) cfg.serpantinumWidgetLayouts
  );
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  prepareDuxSettings = writeZshApplication {
    name = "dux-prepare-settings";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    runtimeEnv = {
      DMS_SETTINGS = toString settingsFile;
      DMS_LOCKSCREEN = "${lockscreenFile}";
      DMS_CONFIG_HOME = config.xdg.configHome;
      DMS_STATE_HOME = config.xdg.stateHome;
    };
    text = builtins.readFile ./dux-shell/files/prepare-settings.zsh;
  };
  prepareSerpantinum = writeZshApplication {
    name = "serpantinum-prepare-settings";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    runtimeEnv = {
      SERPANTINUM_AUDIO_DEFAULTS = "${./dux-shell/files/audio.state}";
      SERPANTINUM_SETTINGS = toString serpantinumSettings;
      SERPANTINUM_WIDGET_LAYOUTS = toString serpantinumWidgetLayouts;
      SERPANTINUM_FONT = fonts.interface;
    };
    text = builtins.readFile ./dux-shell/files/prepare-serpantinum.zsh;
  };
  themeCommand = writeZshApplication {
    name = "desktop-shell-wallpaper-theme";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.diffutils
      pkgs.jq
    ];
    runtimeEnv = {
      WALLPAPER_THEME_PALETTE = config.t4ko.wallpaper.themePaletteFile;
      WALLPAPER_THEME_DUX_CACHE = config.xdg.cacheHome;
      WALLPAPER_THEME_STATE = config.xdg.stateHome;
    };
    text = builtins.readFile ./dux-shell/files/apply-wallpaper-theme.zsh;
  };
  volumePanel = ./dux-shell/files/volume-panel.qml;
  command = writeZshApplication {
    name = "desktop-shell";
    runtimeEnv = {
      DESKTOP_VOLUME_PANEL = "${volumePanel}";
      WALLPAPER_WORKSHOP_COMMAND = lib.getExe config.t4ko.wallpaper.workshopCommand;
    };
    runtimeInputs = [
      pkgs.bash
      pkgs.coreutils
      duxShell
      duxTools
      localPackages.inir
      noctalia
      pkgs.jq
      pkgs.niri
      pkgs.pulseaudio
      pkgs.python3
      pkgs.systemd
      pkgs.tesseract
      pkgs.util-linux
      pkgs.wf-recorder
      serpantinum
    ];
    text = builtins.readFile ./dux-shell/files/desktop-shell.zsh;
  };
  waitForNotifications = writeZshApplication {
    name = "wait-for-desktop-notifications";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.systemd
    ];
    text = builtins.readFile ./dux-shell/files/wait-for-notifications.zsh;
  };
  classicTarget = "classic-desktop.target";
  duxUnit = "dux-shell.service";
  serpantinumUnit = "serpantinum.service";
  serpantinumPrepareUnit = "serpantinum-prepare.service";
  serpantinumWidgetsUnit = "serpantinum-desktop-widgets.service";
  graphicalSession = "graphical-session.target";
  systemctl = lib.getExe' pkgs.systemd "systemctl";
  runtimePath = lib.makeBinPath [
    codexbar
    duxShell
    duxTools
    pkgs.coreutils
    pkgs.ffmpeg
    pkgs.findutils
    pkgs.gawk
    pkgs.gnugrep
    pkgs.gnused
    pkgs.imagemagick
    pkgs.jq
    pkgs.pipewire
    pkgs.procps
    pkgs.systemd
    pkgs.util-linux
    pkgs.wf-recorder
    pkgs.xdg-utils
    serpantinum
  ];
  shellPath = "PATH=${runtimePath}:${config.home.profileDirectory}/bin:/run/current-system/sw/bin";
  xdgEnvironment = [
    "XDG_CONFIG_HOME=${config.xdg.configHome}"
    "XDG_CACHE_HOME=${config.xdg.cacheHome}"
    "XDG_DATA_HOME=${config.xdg.dataHome}"
    "XDG_STATE_HOME=${config.xdg.stateHome}"
  ];
  visualizerEnvironment = "SERPANTINUM_VISUALIZER_SINK=serpantinum_sink";
  classicUnit = {
    PartOf = [
      graphicalSession
      classicTarget
    ];
    After = [ "niri.service" ];
  };
in
{
  options.t4ko.desktopShell = {
    enable = lib.mkEnableOption "Dux Shell and Niri desktop shell switching";
    serpantinumWidgetLayouts = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      description = "Initial Serpantinum desktop widget layout file for each monitor output.";
    };
    command = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      internal = true;
      default = command;
      description = "Command for switching desktop shells and opening their panels.";
    };
    themeCommand = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      internal = true;
      default = themeCommand;
      description = "Apply the generated Wallpaper Engine palette to the desktop shells.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      command
      duxShell
      serpantinum
    ];

    xdg.configFile."dms/plugins/codexUsage".source = ./dux-shell/files/codex-usage;

    xdg.desktopEntries.workshop-wallpaper = {
      name = "Wallpaper (Steam Workshop)";
      genericName = "Serpantinum Wallpaper Picker";
      exec = "${lib.getExe command} wallpaper";
      icon = "preferences-desktop-wallpaper";
      categories = [
        "Settings"
        "DesktopSettings"
      ];
    };

    systemd.user = {
      paths.desktop-shell-wallpaper-theme = {
        Unit = {
          Description = "Watch the Wallpaper Engine palette for the desktop shells";
          PartOf = [ graphicalSession ];
        };
        Path.PathChanged = config.t4ko.wallpaper.themePaletteFile;
        Install.WantedBy = [ graphicalSession ];
      };

      targets.classic-desktop.Unit = {
        Description = "Waybar and iNiR desktop";
        PartOf = [ graphicalSession ];
        Conflicts = [
          duxUnit
          serpantinumUnit
        ];
        Requires = [
          "desktop-noctalia.service"
          "inir.service"
          "waybar.service"
        ];
        Wants = [
          "desktop-penso-dock.service"
          "desktop-wallpaper-restore.service"
        ];
      };

      services = {
        desktop-shell-wallpaper-theme = {
          Unit = {
            Description = "Apply the Wallpaper Engine palette to the desktop shells";
            ConditionPathExists = config.t4ko.wallpaper.themePaletteFile;
          };
          Service = {
            Type = "oneshot";
            ExecStart = lib.getExe themeCommand;
          };
          Install.WantedBy = [ graphicalSession ];
        };

        dux-shell = {
          Unit = {
            Description = "Dux Shell desktop";
            PartOf = [ graphicalSession ];
            After = [
              "niri.service"
              graphicalSession
              serpantinumPrepareUnit
            ];
            Requisite = [ graphicalSession ];
            Before = [ "tray.target" ];
            Conflicts = [
              classicTarget
              serpantinumUnit
              "inir.service"
              "waybar.service"
            ];
            Wants = [
              "inir-capture.service"
              "serpantinum-audio.service"
              serpantinumPrepareUnit
              serpantinumWidgetsUnit
              "dux-search.service"
              "dux-wallpaper-restore.service"
            ];
          };
          Service = {
            Type = "notify";
            NotifyAccess = "main";
            Environment = xdgEnvironment ++ [
              shellPath
              visualizerEnvironment
              "DMS_DISABLE_MATUGEN=1"
              "QS_DISABLE_CRASH_HANDLER=1"
            ];
            ExecStartPre = lib.getExe prepareDuxSettings;
            ExecStart = "${lib.getExe duxShell} run --session";
            Restart = "on-failure";
            RestartSec = "2s";
            TimeoutStartSec = "90s";
          };
          Install.WantedBy = [ graphicalSession ];
        };

        serpantinum-prepare = {
          Unit.Description = "Prepare Serpantinum settings, audio state and widgets";
          Service = {
            Type = "oneshot";
            Environment = xdgEnvironment;
            ExecStart = lib.getExe prepareSerpantinum;
          };
        };

        serpantinum-audio = {
          Unit = {
            Description = "Serpantinum equalizer and audio processor";
            PartOf = [ duxUnit ];
            Requires = [ serpantinumPrepareUnit ];
            After = [
              duxUnit
              "pipewire.service"
              serpantinumPrepareUnit
            ];
          };
          Service = {
            Environment = xdgEnvironment;
            ExecStart = "${lib.getExe' serpantinum "serpantinum-audio"} daemon";
            Restart = "on-failure";
          };
        };

        serpantinum-desktop-widgets = {
          Unit = {
            Description = "Serpantinum desktop widgets for Dux Shell";
            PartOf = [ duxUnit ];
            Requires = [ serpantinumPrepareUnit ];
            After = [
              duxUnit
              serpantinumPrepareUnit
            ];
            Conflicts = [ serpantinumUnit ];
          };
          Service = {
            Environment = xdgEnvironment ++ [
              shellPath
              visualizerEnvironment
            ];
            ExecStart = lib.getExe' duxShell "serpantinum-desktop-widgets";
            Restart = "on-failure";
          };
        };

        serpantinum-volume-panel = {
          Unit = {
            Description = "Serpantinum volume panel for Dux Shell";
            PartOf = [ duxUnit ];
            Requisite = [ duxUnit ];
            Requires = [ serpantinumPrepareUnit ];
            After = [
              duxUnit
              serpantinumPrepareUnit
            ];
          };
          Service = {
            Environment = xdgEnvironment ++ [
              shellPath
              "SERPANTINUM_VOLUME_COMPONENT=${duxShell}/share/quickshell/dms/Modules/DDash/Serpantinum/volume/VolumePopup.qml"
            ];
            ExecStart = "${lib.getExe' duxTools "qs"} -p ${volumePanel} --no-duplicate";
          };
        };

        dux-search = {
          Unit = {
            Description = "Dux local file search";
            PartOf = [ duxUnit ];
            After = [ duxUnit ];
            ConditionPathIsDirectory = config.xdg.userDirs.documents;
          };
          Service.ExecStart = ''${lib.getExe' duxTools "dsearch"} serve --socket --exclude-hidden --root "${config.xdg.userDirs.documents}"'';
        };

        dux-wallpaper-restore = {
          Unit = {
            Description = "Resume the selected Wallpaper Engine wallpapers";
            PartOf = [ duxUnit ];
            After = [ duxUnit ];
            ConditionPathExists = config.t4ko.wallpaper.workshopSelectionFile;
          };
          Service = {
            Type = "oneshot";
            ExecStart = "${lib.getExe config.t4ko.wallpaper.workshopCommand} restore";
          };
        };

        serpantinum = {
          Unit = {
            Description = "Serpantinum desktop";
            PartOf = [ graphicalSession ];
            Requires = [ serpantinumPrepareUnit ];
            After = [
              "niri.service"
              serpantinumPrepareUnit
            ];
            Conflicts = [
              classicTarget
              duxUnit
              "inir.service"
              "inir-capture.service"
              "waybar.service"
              "serpantinum-audio.service"
            ];
          };
          Service = {
            Type = "exec";
            Environment = xdgEnvironment ++ [
              shellPath
              visualizerEnvironment
            ];
            ExecStart = "${lib.getExe' serpantinum "serpantinumd"} start";
            ExecStartPost = "${lib.getExe waitForNotifications} ${serpantinumUnit}";
            Restart = "on-failure";
            TimeoutStartSec = "30s";
          };
        };

        desktop-noctalia = {
          Unit = classicUnit // {
            Description = "Noctalia panels and tray for the classic desktop";
          };
          Service.ExecStart = lib.getExe noctalia;
        };

        desktop-penso-dock = {
          Unit = classicUnit // {
            Description = "Penso Dock for the classic desktop";
          };
          Service.ExecStart = lib.getExe pensoDock;
        };

        desktop-wallpaper-restore = {
          Unit = classicUnit // {
            Description = "Restore the Wallpaper Engine preset for the classic desktop";
          };
          Service = {
            Type = "oneshot";
            ExecStart = lib.getExe config.t4ko.wallpaper.restoreCommand;
          };
        };

        wallpaper-engine.Unit.PartOf = [
          duxUnit
          classicTarget
        ];
        wallpaper-backdrop.Service.ExecCondition = lib.mkBefore [
          "${systemctl} --user is-active --quiet ${classicTarget}"
        ];
        wallpaper-time-of-day.Service = lib.mkIf config.t4ko.wallpaper.scheduleEnabled {
          ExecCondition = "${systemctl} --user is-active --quiet ${classicTarget}";
        };
      };
    };
  };
}
