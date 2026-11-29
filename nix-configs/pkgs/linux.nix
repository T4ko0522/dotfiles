{
  codexDesktopBasePackage,
  duxCommon,
  duxShellPackage,
  duxPkgs,
  serpantinumPackage,
  inirPackage,
  linuxWallpaperenginePackage,
  pkgs,
  vicinaeExtensionLib,
}:
let
  serpantinum = serpantinumPackage.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./serpantinum/spectrum.patch ];
  });
  duxFontAssets = "${duxCommon}/DCommon/assets/fonts";
  duxTools = pkgs.symlinkJoin {
    name = "dux-shell-tools";
    paths = with duxPkgs; [
      quickshell
      matugen
      dux-search
      dux-calendar
      dux-gop
      cava
      wl-clipboard
      cliphist
      grim
      slurp
    ];
  };
in
{
  chiffonCursor = import ./chiffon-cursor/package.nix {
    inherit pkgs;
    inherit (pkgs) lib;
  };
  codexDesktop = pkgs.callPackage ./codex-desktop/package.nix {
    basePackage = codexDesktopBasePackage;
  };
  inherit duxTools;
  duxFonts = pkgs.runCommand "dux-shell-fonts" { } ''
    install -Dm644 -t "$out/share/fonts/truetype/google-sans-flex" ${duxFontAssets}/google-sans-flex/GoogleSansFlex.ttf
    install -Dm644 -t "$out/share/fonts/truetype/fira-code-nerd-font" ${duxFontAssets}/nerd-fonts/FiraCodeNerdFont-Regular.ttf
    install -Dm644 -t "$out/share/fonts/truetype/dm-serif-display" ${duxFontAssets}/dm-serif-display/DMSerifDisplay-Regular.ttf
    install -Dm644 ${duxFontAssets}/google-sans-flex/OFL.txt "$out/share/licenses/dux-shell-fonts/google-sans-flex"
    install -Dm644 ${duxFontAssets}/nerd-fonts/LICENSE "$out/share/licenses/dux-shell-fonts/fira-code-nerd-font"
    install -Dm644 ${duxFontAssets}/dm-serif-display/OFL.txt "$out/share/licenses/dux-shell-fonts/dm-serif-display"
  '';
  duxShell = pkgs.callPackage ./dux-shell/package.nix {
    inherit duxShellPackage;
    serpantinumPackage = serpantinum;
    inherit duxTools;
    duxQtMultimedia = duxPkgs.qt6.qtmultimedia;
  };
  inherit serpantinum;
  codexbar = pkgs.callPackage ./codexbar/package.nix { };
  inir = pkgs.callPackage ./inir/package.nix { inherit inirPackage; };
  librepods = pkgs.callPackage ./librepods/package.nix { };
  linuxWallpaperengine = linuxWallpaperenginePackage.overrideAttrs (old: {
    # Like Scene, Video must yield when another output fills the shared program cache.
    patches = (old.patches or [ ]) ++ [
      (pkgs.writeText "video-program-backpressure.patch" ''
        --- a/crates/app/src/render/video/programs.rs
        +++ b/crates/app/src/render/video/programs.rs
        @@ -8,7 +8,7 @@
         use wallpaperengine_media::{AllocationKind, CompileOutcome, ShaderSource, VideoCompiler};
         use wallpaperengine_platform::{
             Result,
        -    gpu_cache::{ProgramArtifact, ProgramLease, ProgramRequest, VideoProgramSource},
        +    gpu_cache::{ProgramArtifact, ProgramLease, ProgramQueueFull, ProgramRequest, VideoProgramSource},
             wayland::{GpuResources, WaylandHost},
         };
         use wallpaperengine_resources::{Budget, Reservation};
        @@ -95,7 +95,8 @@
                                     result: None,
                                 })
                             }
        -                    Err(e) => s.fail(e.to_string()),
        +                    Err(error) if error.is::<ProgramQueueFull>() => s.queued = Some(artifact),
        +                    Err(error) => s.fail(error.to_string()),
                         }
                     }
                 }
      '')
    ];
    # The control tests persist settings under short deadlines.
    RUST_TEST_THREADS = "1";
    dontUseCargoParallelTests = true;
  });
  niriWithDiagnostics = pkgs.callPackage ./niri-with-diagnostics/package.nix { };
  pensoDock = pkgs.callPackage ./penso-dock/package.nix { };
  vicinaeExtensions = import ./vicinae-extensions {
    inherit pkgs;
    inherit (vicinaeExtensionLib) mkRayCastExtension mkVicinaeExtension;
  };
  waycal = pkgs.callPackage ./waycal/package.nix { };
  xwaylandSatellite = pkgs.xwayland-satellite;
  wivrnNvenc = pkgs.callPackage ./wivrn/package.nix { cudaSupport = true; };
}
