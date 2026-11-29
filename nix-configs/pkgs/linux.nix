{
  codexDesktopBasePackage,
  inirPackage,
  linuxWallpaperenginePackage,
  pkgs,
  vicinaeExtensionLib,
}:
{
  chiffonCursor = import ./chiffon-cursor/package.nix {
    inherit pkgs;
    inherit (pkgs) lib;
  };
  codexDesktop = pkgs.callPackage ./codex-desktop/package.nix {
    basePackage = codexDesktopBasePackage;
  };
  codexbar = pkgs.callPackage ./codexbar/package.nix { };
  inir = pkgs.callPackage ./inir/package.nix { inherit inirPackage; };
  kooha = pkgs.callPackage ./kooha/package.nix { };
  librepods = pkgs.callPackage ./librepods/package.nix { };
  linuxWallpaperengine = linuxWallpaperenginePackage.overrideAttrs {
    # The control tests persist settings under short deadlines.
    RUST_TEST_THREADS = "1";
    dontUseCargoParallelTests = true;
  };
  niriWithDiagnostics = pkgs.callPackage ./niri-with-diagnostics/package.nix { };
  pensoDock = pkgs.callPackage ./penso-dock/package.nix { };
  swaynotificationcenterSlide = pkgs.callPackage ./swaynotificationcenter/package.nix { };
  vicinaeExtensions = import ./vicinae-extensions {
    inherit pkgs;
    inherit (vicinaeExtensionLib) mkRayCastExtension mkVicinaeExtension;
  };
  waycal = pkgs.callPackage ./waycal/package.nix { };
  xwaylandSatellite = pkgs.xwayland-satellite;
  wivrnNvenc = pkgs.callPackage ./wivrn/package.nix { cudaSupport = true; };
}
