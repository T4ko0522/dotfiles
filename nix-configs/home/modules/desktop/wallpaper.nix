{
  config,
  lib,
  localPackages,
  pkgs,
  ...
}:
let
  writeZshApplication = import ../../../lib/write-zsh-application.nix { inherit pkgs; };
  cfg = config.t4ko.wallpaper;
  backdropCacheDir = "${config.xdg.cacheHome}/wallpaper-engine-backdrop";
  engineSettingsFile = "${config.xdg.configHome}/linux-wallpaperengine/settings.json";
  workshopSelectionFile = "${config.xdg.stateHome}/wallpaper-engine-workshop/selected";
  enginePackage = localPackages.linuxWallpaperengine;
  engineCommand = lib.getExe enginePackage;
  engineUnit = "wallpaper-engine.service";
  themeOutput = lib.findFirst (
    output: config.t4ko.niri.monitors.${output}.focusAtStartup or false
  ) "" cfg.monitors;
  wallpaperCatalogue = import ./wallpaper/presets/color-groups.nix;
  wallpaperGroups = removeAttrs wallpaperCatalogue [ "DP-1" ];
  wallpaperPalettes = import ../../../lib/wallpaper-theme-palettes.nix;
  groupAssignments = lib.concatLists (
    lib.mapAttrsToList (group: map (id: lib.nameValuePair id group)) wallpaperGroups
  );
  groupsFile = pkgs.writeText "wallpaper-color-groups.json" (
    builtins.toJSON (builtins.listToAttrs groupAssignments)
  );
  ecoModeStateFile = config.t4ko.ecoMode.enabledFile;
  monitorScalingType = lib.types.attrsOf (
    lib.types.enum [
      "stretch"
      "fit"
      "fill"
      "default"
    ]
  );
  presetType = lib.types.submodule {
    options = {
      wallpaperId = lib.mkOption {
        type = lib.types.str;
        description = "Wallpaper Engine wallpaper ID used by this preset.";
      };

      monitors = lib.mkOption {
        type = lib.types.nullOr (lib.types.listOf lib.types.str);
        default = null;
        description = "Niri outputs for this preset. Uses t4ko.wallpaper.monitors when null.";
      };

      perMonitor = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
        description = "Wallpaper Engine wallpaper IDs keyed by monitor name. Overrides wallpaperId for matching monitors.";
      };

      perMonitorScaling = lib.mkOption {
        type = monitorScalingType;
        default = { };
        description = "linux-wallpaperengine scaling modes keyed by monitor name.";
      };
    };
  };
  mkPresetMonitors = preset: if preset.monitors == null then cfg.monitors else preset.monitors;
  mkWallpaperIdForMonitor = preset: monitor: preset.perMonitor.${monitor} or preset.wallpaperId;
  timePresetNames = [
    "morning"
    "day"
    "evening"
    "night"
    "midnight"
  ];
  themeFiles = {
    day = ./wallpaper/presets/day.nix;
    evening = ./wallpaper/presets/evening.nix;
    midnight = ./wallpaper/presets/midnight.nix;
    morning = ./wallpaper/presets/morning.nix;
    night = ./wallpaper/presets/night.nix;
    madomagi = ./wallpaper/presets/madomagi.nix;
  };
  defaultPresets = lib.mapAttrs (
    _: themeFile:
    import themeFile {
      inherit (cfg) wallpaperId;
    }
  ) themeFiles;
  availablePresets = lib.concatStringsSep " " (lib.attrNames cfg.presets);
  inherit (cfg) general playback;
  # The engine persists snake_case keys and tagged render diagnostics.
  engineKeys = lib.mapAttrs' (
    name: value:
    let
      upper = lib.stringToCharacters "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
      key = builtins.replaceStrings upper (map (c: "_${lib.toLower c}") upper) name;
    in
    lib.nameValuePair key value
  );
  diagnostics = map (
    entry:
    let
      mode = if builtins.isString entry then entry else builtins.head (builtins.attrNames entry);
    in
    {
      kind = lib.replaceStrings [ "-" ] [ "_" ] mode;
    }
    // lib.optionalAttrs (builtins.isAttrs entry) { id = entry.${mode}; }
  ) playback.renderDebug;
  engineConfig = pkgs.writeText "wallpaper-settings.json" (
    builtins.toJSON {
      general = engineKeys general;
      playback = engineKeys (playback // { renderDebug = diagnostics; });
    }
  );
  configureEngine = writeZshApplication {
    name = "wallpaper-settings";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.util-linux
    ];
    runtimeEnv = {
      WALLPAPER_CONFIG = toString engineConfig;
      WALLPAPER_ENGINE_SETTINGS = engineSettingsFile;
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-settings.zsh;
  };
  runtimeArgs = [
    "--assets-dir"
    cfg.assetsDir
    "--fps"
    (toString playback.fps)
    "--web-render-scale"
    (toString playback.webRenderScale)
    "--hwdec"
    playback.hwdec
    "--video-decode-size"
    playback.videoDecodeSize
    "--layer"
    playback.layer
  ]
  ++ (
    if playback.audioEnabled then
      [
        "--volume"
        (toString playback.volume)
      ]
    else
      [ "--silent" ]
  )
  ++ lib.optional (!playback.automute) "--noautomute"
  ++ lib.optional (!playback.audioProcessing) "--no-audio-processing"
  ++ lib.optional (!playback.pauseOnFullscreen) "--no-fullscreen-pause"
  ++ lib.optional playback.fullscreenPauseOnlyActive "--fullscreen-pause-only-active"
  ++ map (id: "--fullscreen-pause-ignore-appid=${id}") playback.fullscreenPauseIgnoreAppIds
  ++ lib.optional (!playback.mouseEnabled) "--disable-mouse"
  ++ lib.optional (!playback.parallaxEnabled) "--disable-parallax"
  ++ lib.optional (!playback.particlesEnabled) "--disable-particles"
  ++ lib.optional playback.dumpStructure "--dump-structure"
  ++ map (
    entry:
    "--render-debug="
    + lib.replaceStrings [ "_" ] [ "-" ] entry.kind
    + lib.optionalString (entry ? id) "=${toString entry.id}"
  ) diagnostics;
  presetTargets = pkgs.writeText "wallpaper-presets.json" (
    builtins.toJSON (
      lib.mapAttrs (
        _: preset:
        map (monitor: {
          inherit monitor;
          wallpaper = mkWallpaperIdForMonitor preset monitor;
          scaling = preset.perMonitorScaling.${monitor} or (cfg.perMonitorScaling.${monitor} or "default");
        }) (mkPresetMonitors preset)
      ) cfg.presets
    )
  );
  waitForEngine = writeZshApplication {
    name = "wallpaper-engine-ready";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.iproute2
    ];
    text = builtins.readFile ./wallpaper/files/wallpaper-engine-ready.sh;
  };
  runWithEngine = writeZshApplication {
    name = "wallpaper-engine-run";
    runtimeEnv = {
      WALLPAPER_ENGINE_UNIT = engineUnit;
      WALLPAPER_SYSTEMD_RUN = lib.getExe' pkgs.systemd "systemd-run";
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-engine-run.sh;
  };
  wallpaperEngineCli = writeZshApplication {
    name = "wallpaperengine-app";
    runtimeEnv = {
      WALLPAPER_ENGINE_CLI = engineCommand;
      WALLPAPER_ENGINE_UNIT = engineUnit;
      WALLPAPER_RUN_WITH_ENGINE = lib.getExe runWithEngine;
      WALLPAPER_SYSTEMCTL = lib.getExe' pkgs.systemd "systemctl";
    };
    text = builtins.readFile ./wallpaper/files/wallpaperengine-app.sh;
  };
  wallpaperEngineGui = writeZshApplication {
    name = "wallpaperengine-gui";
    text = ''exec ${lib.getExe runWithEngine} ${lib.getExe' enginePackage "wallpaperengine-gui"} "$@"'';
  };
  wallpaperThemeCommand = writeZshApplication {
    name = "wallpaper-theme";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.niri
    ];
    runtimeEnv = {
      WALLPAPER_ENGINE_SETTINGS = engineSettingsFile;
      WALLPAPER_THEME_GROUPS = toString groupsFile;
      WALLPAPER_THEME_OUTPUT = themeOutput;
      WALLPAPER_THEME_PALETTE = cfg.themePaletteFile;
      WALLPAPER_THEME_PALETTES = toString (
        pkgs.writeText "wallpaper-theme-palettes.json" (builtins.toJSON wallpaperPalettes)
      );
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-theme.zsh;
  };
  wallpaperBackdropCommand = writeZshApplication {
    name = "wallpaper-refresh-backdrops";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.niri
      pkgs.util-linux
    ];
    runtimeEnv = {
      WALLPAPER_BACKDROP_CACHE = backdropCacheDir;
      WALLPAPER_CAPTURE_DELAY_MS = "2000";
      WALLPAPER_ENGINE_CLI = engineCommand;
      WALLPAPER_ENGINE_SETTINGS = engineSettingsFile;
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-refresh-backdrops.sh;
  };
  wallpaperApplyCommand = writeZshApplication {
    name = "wallpaper-apply";
    runtimeInputs = [
      pkgs.jq
      pkgs.niri
      pkgs.util-linux
    ];
    runtimeEnv = {
      WALLPAPER_ENGINE_CLI = engineCommand;
      WALLPAPER_PLAYBACK_ARGS = runtimeArgs;
      WALLPAPER_PRESETS_FILE = toString presetTargets;
      WALLPAPER_WORKSHOP_SELECTION = workshopSelectionFile;
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-apply.sh;
  };
  wallpaperPresetCommand = writeZshApplication {
    name = "wallpaper-preset";
    runtimeInputs = [ pkgs.jq ];
    runtimeEnv = {
      WALLPAPER_APPLY = lib.getExe wallpaperApplyCommand;
      WALLPAPER_AVAILABLE_PRESETS = availablePresets;
      WALLPAPER_ECO_MODE_FILE = ecoModeStateFile;
      WALLPAPER_PRESETS_FILE = toString presetTargets;
      WALLPAPER_RUN_WITH_ENGINE = lib.getExe runWithEngine;
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-preset.sh;
  };
  workshopCommand = writeZshApplication {
    name = "wallpaper-workshop";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.niri
      pkgs.util-linux
    ];
    runtimeEnv = {
      WALLPAPER_ECO_MODE_FILE = ecoModeStateFile;
      WALLPAPER_ENGINE_CLI = engineCommand;
      WALLPAPER_ENGINE_SETTINGS = engineSettingsFile;
      WALLPAPER_PLAYBACK_ARGS = runtimeArgs;
      WALLPAPER_RUN_WITH_ENGINE = lib.getExe runWithEngine;
      WALLPAPER_WORKSHOP_CACHE = "${config.xdg.cacheHome}/wallpaper-engine-workshop";
      WALLPAPER_WORKSHOP_FALLBACK = "${../../../assets/wallpapers/black-plaine-nix.png}";
      WALLPAPER_WORKSHOP_THUMBNAILS = "${config.xdg.configHome}/wallpaper-engine-workshop/thumbnails";
      WALLPAPER_THEME_GROUPS = toString groupsFile;
      WALLPAPER_WORKSHOP_GROUP_NAMES = builtins.toJSON (lib.attrNames wallpaperGroups);
      WALLPAPER_WORKSHOP_DP1_GROUPS = builtins.toJSON wallpaperCatalogue.DP-1;
      WALLPAPER_WORKSHOP_SCALING = builtins.toJSON cfg.perMonitorScaling;
      WALLPAPER_WORKSHOP_SELECTION = workshopSelectionFile;
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-workshop.zsh;
  };
  wallpaperRestoreCommand = writeZshApplication {
    name = "wallpaper-restore";
    runtimeInputs = [ pkgs.coreutils ];
    runtimeEnv = {
      WALLPAPER_ACTIVE_PRESET = cfg.activePreset;
      WALLPAPER_PRESET = lib.getExe wallpaperPresetCommand;
      WALLPAPER_WORKSHOP = lib.getExe workshopCommand;
      WALLPAPER_SCHEDULE_ENABLED = lib.boolToString cfg.scheduleEnabled;
      WALLPAPER_MORNING_PRESET = cfg.timePresets.morning or "";
      WALLPAPER_DAY_PRESET = cfg.timePresets.day or "";
      WALLPAPER_EVENING_PRESET = cfg.timePresets.evening or "";
      WALLPAPER_NIGHT_PRESET = cfg.timePresets.night or "";
      WALLPAPER_MIDNIGHT_PRESET = cfg.timePresets.midnight or "";
    };
    text = builtins.readFile ./wallpaper/files/wallpaper-restore.sh;
  };
in
{
  imports = [ ./wallpaper/settings.nix ];

  options.t4ko.wallpaper = {
    themePaletteFile = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      description = "Path to the palette selected by the active wallpaper's color group.";
    };

    wallpaperId = lib.mkOption {
      type = lib.types.str;
      default = "1810612745";
      description = "Fallback Wallpaper Engine wallpaper ID used by the default preset.";
    };

    assetsDir = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/.local/share/Steam/steamapps/common/wallpaper_engine/assets";
      description = "Wallpaper Engine assets directory.";
    };

    fallbackImage = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = ../../../assets/wallpapers/black-plaine-nix.png;
      description = ''
        Static wallpaper rendered by swaybg on every output. It is spawned before
        linux-wallpaperengine so that it stays visible whenever the engine fails to
        start or crashes. Set to null to disable the static fallback entirely.
      '';
    };

    fallbackMode = lib.mkOption {
      type = lib.types.enum [
        "stretch"
        "fit"
        "fill"
        "center"
        "tile"
        "solid_color"
      ];
      default = "fill";
      description = "swaybg scaling mode used for the static fallback image.";
    };

    monitors = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = lib.attrNames config.t4ko.niri.monitors;
      defaultText = lib.literalExpression "lib.attrNames config.t4ko.niri.monitors";
      description = "Niri screen roots that receive the configured wallpaper. Defaults to the monitors defined in t4ko.niri.monitors for the active host.";
    };

    perMonitorScaling = lib.mkOption {
      type = monitorScalingType;
      default = { };
      description = "Default Wallpaper Engine scaling modes by output. Presets can override individual outputs.";
    };

    activePreset = lib.mkOption {
      type = lib.types.str;
      default = "midnight";
      description = "Fallback wallpaper preset used when time-based switching is disabled.";
    };

    scheduleEnabled = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Select a wallpaper preset by time of day when running wallpaper-restore.";
    };

    timePresets = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {
        morning = "morning";
        day = "day";
        evening = "evening";
        night = "night";
        midnight = "midnight";
      };
      description = ''
        Wallpaper presets selected by time of day: morning 05:00-10:59, day
        11:00-15:59, evening 16:00-18:59, night 19:00-01:59, and midnight
        02:00-04:59.
      '';
    };

    general = lib.mkOption {
      type = lib.types.submodule ./wallpaper/general.nix;
      default = { };
      description = "Daemon settings applied before Wallpaper Engine starts.";
    };

    playback = lib.mkOption {
      type = lib.types.submodule ./wallpaper/playback.nix;
      default = { };
      description = "Playback settings for saved wallpapers, presets and Workshop selections.";
    };

    presets = lib.mkOption {
      type = lib.types.attrsOf presetType;
      default = defaultPresets;
      description = "Named Wallpaper Engine presets.";
    };

    presetCommand = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      description = "Command that applies a Wallpaper Engine preset.";
    };

    workshopCommand = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      description = "Command that lists installed Workshop wallpapers and manages their output assignments.";
    };

    workshopSelectionFile = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      description = "JSON file containing the last Workshop wallpaper selected on each output.";
    };

    restoreCommand = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      description = "Command that restores the configured wallpaper unless eco mode is enabled.";
    };
  };

  config = {
    t4ko.wallpaper = {
      themePaletteFile = "${config.xdg.stateHome}/wallpaper-engine/theme.json";
      presetCommand = wallpaperPresetCommand;
      restoreCommand = wallpaperRestoreCommand;
      inherit workshopCommand workshopSelectionFile;
    };

    assertions = [
      {
        assertion =
          general.imageBufferBytes <= general.cpuActiveBytes
          && general.cpuQueueBytes <= general.cpuActiveBytes;
        message = "t4ko.wallpaper.general.imageBufferBytes and cpuQueueBytes must each fit within cpuActiveBytes.";
      }
      {
        assertion =
          builtins.length groupAssignments
          == builtins.length (builtins.attrNames (builtins.listToAttrs groupAssignments))
          && lib.all (group: builtins.hasAttr group wallpaperPalettes) (builtins.attrNames wallpaperGroups);
        message = "Wallpaper color groups must use defined palettes and each Workshop ID may appear in only one group.";
      }
      {
        assertion = lib.all (group: builtins.hasAttr group wallpaperPalettes) (
          builtins.attrNames wallpaperCatalogue.DP-1
        );
        message = "DP-1 wallpaper color groups must use defined palettes.";
      }
      {
        assertion = lib.hasAttr cfg.activePreset cfg.presets;
        message = "t4ko.wallpaper.activePreset must be one of: ${lib.concatStringsSep ", " (lib.attrNames cfg.presets)}";
      }
      {
        assertion =
          !cfg.scheduleEnabled
          || lib.all (
            name: lib.hasAttr name cfg.timePresets && lib.hasAttr cfg.timePresets.${name} cfg.presets
          ) timePresetNames;
        message = "Every t4ko.wallpaper.timePresets value must refer to a configured preset.";
      }
    ];

    xdg.desktopEntries.linux-wallpaperengine = {
      name = "Linux Wallpaper Engine";
      exec = lib.getExe wallpaperEngineGui;
      categories = [
        "Settings"
        "DesktopSettings"
      ];
    };

    systemd.user = {
      services = {
        wallpaper-workshop-rotate = {
          Unit = {
            Description = "Rotate Workshop wallpapers by color group";
            PartOf = [ "graphical-session.target" ];
            After = [ engineUnit ];
            ConditionPathExists = [
              workshopSelectionFile
              "!${ecoModeStateFile}"
            ];
          };
          Service = {
            Type = "oneshot";
            ExecCondition = "${lib.getExe' pkgs.systemd "systemctl"} --user is-active --quiet ${engineUnit}";
            ExecStart = "${lib.getExe workshopCommand} rotate";
          };
        };

        wallpaper-engine = {
          Unit = {
            Description = "Linux Wallpaper Engine daemon";
            PartOf = [ "graphical-session.target" ];
            ConditionPathExists = "!${ecoModeStateFile}";
          };
          Service = {
            Type = "exec";
            ExecStartPre = lib.getExe configureEngine;
            ExecStart = "${engineCommand} --daemon";
            ExecStartPost = lib.getExe waitForEngine;
            Restart = "on-failure";
            TimeoutStartSec = "10s";
          };
        };

        wallpaper-backdrop = {
          Unit = {
            Description = "Capture Wallpaper Engine backgrounds for niri Overview";
            After = [ engineUnit ];
            PartOf = [ engineUnit ];
            StartLimitIntervalSec = 0;
            ConditionPathExists = [
              engineSettingsFile
              "!${ecoModeStateFile}"
            ];
          };
          Service = {
            Type = "oneshot";
            ExecCondition = "${lib.getExe' pkgs.systemd "systemctl"} --user is-active --quiet ${engineUnit}";
            ExecStart = lib.getExe wallpaperBackdropCommand;
          };
          Install.WantedBy = [ engineUnit ];
        };

        wallpaper-backdrop-display = {
          Unit = {
            Description = "Display Wallpaper Engine captures in niri Overview";
            BindsTo = [ engineUnit ];
            After = [
              engineUnit
              "wallpaper-backdrop.service"
            ];
          };
          Service = {
            Environment = [
              "WALLPAPER_BACKDROP_CACHE=${backdropCacheDir}"
              "QS_DISABLE_POLKIT=1"
            ];
            ExecStart = "${lib.getExe pkgs.quickshell} -p ${./wallpaper/files/overview-backdrop.qml}";
            Restart = "on-failure";
          };
          Install.WantedBy = [ engineUnit ];
        };

        wallpaper-theme = {
          Unit = {
            Description = "Apply the fixed palette for the active wallpaper group";
            PartOf = [ "graphical-session.target" ];
            After = [ engineUnit ];
            StartLimitIntervalSec = 0;
            ConditionPathExists = [
              engineSettingsFile
              "!${ecoModeStateFile}"
            ];
          };
          Service = {
            Type = "oneshot";
            ExecCondition = "${lib.getExe' pkgs.systemd "systemctl"} --user is-active --quiet ${engineUnit}";
            ExecStart = lib.getExe wallpaperThemeCommand;
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
      };

      timers.wallpaper-workshop-rotate = {
        Unit = {
          Description = "Check Workshop wallpaper rotation deadlines";
          PartOf = [ "graphical-session.target" ];
        };
        Timer = {
          OnCalendar = "minutely";
          AccuracySec = "1s";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

      paths.wallpaper-backdrop = {
        Unit = {
          Description = "Watch Wallpaper Engine assignments for niri Overview";
          PartOf = [ "graphical-session.target" ];
        };
        Path.PathChanged = engineSettingsFile;
        Install.WantedBy = [ "graphical-session.target" ];
      };

      paths.wallpaper-theme = {
        Unit = {
          Description = "Watch Wallpaper Engine assignments for color theme changes";
          PartOf = [ "graphical-session.target" ];
        };
        Path.PathChanged = engineSettingsFile;
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };

    home.packages = [
      wallpaperEngineCli
      wallpaperEngineGui
      wallpaperPresetCommand
      wallpaperRestoreCommand
    ];
  };
}
