{ lib, ... }:
let
  option =
    type: default: description:
    lib.mkOption { inherit type default description; };
  toggle = option lib.types.bool;
  debugMode =
    lib.types.either
      (lib.types.enum [
        "base-only"
        "no-solid-final"
        "pass-log"
      ])
      (
        lib.types.addCheck (lib.types.attrsOf (lib.types.ints.between (-2147483648) 2147483647)) (
          entry:
          builtins.length (builtins.attrNames entry) == 1
          && lib.elem (builtins.head (builtins.attrNames entry)) [
            "object"
            "skip-object"
            "skip-effect"
          ]
        )
      );
in
{
  options = {
    fps = option (lib.types.ints.between 1 60) 30 "Frame rate limit.";
    idleFpsLimit = toggle false "Cap rendering at 15 FPS after 10 minutes of inactivity.";
    webRenderScale =
      option (lib.types.ints.between 1 100) 100
        "Web wallpaper resolution as a percentage of the output size.";
    hwdec = option (lib.types.enum [
      "auto"
      "nvdec-copy"
      "no"
    ]) "auto" "Video hardware decoder.";
    videoDecodeSize = option (lib.types.enum [
      "original"
      "output"
    ]) "original" "Decode videos at original or output resolution.";
    limitSceneBuffers = toggle false "Limit Scene effect and layer buffers to the output size.";
    layer = option (lib.types.enum [
      "background"
      "bottom"
      "top"
      "overlay"
    ]) "bottom" "Wayland layer for wallpaper surfaces.";
    pauseOnFullscreen = toggle true "Pause under fullscreen applications.";
    fullscreenPausePerOutput = toggle false "Pause only outputs covered by fullscreen applications.";
    fullscreenReleaseResources = toggle false "Release rendering resources during fullscreen pauses.";
    fullscreenPauseOnlyActive = toggle false "Only consider the active fullscreen application.";
    fullscreenPauseIgnoreAppIds =
      option (lib.types.listOf lib.types.nonEmptyStr) [ ]
        "Wayland app ID substrings excluded from fullscreen detection.";
    audioEnabled = toggle true "Play wallpaper audio.";
    volume = option (lib.types.ints.between 0 128) 15 "Volume when wallpaper audio is enabled.";
    automute = toggle true "Mute wallpaper audio when other applications play sound.";
    audioProcessing = toggle true "Enable audio-reactive effects.";
    mouseEnabled = toggle true "Enable pointer interaction.";
    mouseTrailsEnabled = toggle true "Show Scene cursor particles and trails.";
    parallaxEnabled = toggle true "Enable parallax effects.";
    particlesEnabled = toggle true "Enable particle effects.";
    dumpStructure = toggle false "Dump scene structure.";
    renderDebug = option (lib.types.listOf debugMode) [ ] ''
      Scene diagnostics, for example [ "pass-log" { "skip-object" = 42; } ].
    '';
  };
}
