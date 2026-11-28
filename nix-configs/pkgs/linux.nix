{
  inirPackage,
  linuxWallpaperenginePackage,
  pkgs,
}: {
  chiffonCursor = import ./chiffon-cursor/package.nix {
    inherit pkgs;
    inherit (pkgs) lib;
  };
  codexbar = pkgs.callPackage ./codexbar/package.nix {};
  inir = pkgs.callPackage ./inir/package.nix {inherit inirPackage;};
  kooha = pkgs.callPackage ./kooha/package.nix {};
  librepods = pkgs.callPackage ./librepods/package.nix {};
  linuxWallpaperengine = linuxWallpaperenginePackage.overrideAttrs (old: {
    # The control tests persist settings under short deadlines.
    RUST_TEST_THREADS = "1";
    preCheck =
      (old.preCheck or "")
      + ''
        wallpaperEngineBuildTmpDir="$TMPDIR"
        wallpaperEngineCheckTmpDir="$(mktemp -d /dev/shm/lwe.XXXXXXXX)"
        export TMPDIR="$wallpaperEngineCheckTmpDir"
      '';
    postCheck =
      (old.postCheck or "")
      + ''
        export TMPDIR="$wallpaperEngineBuildTmpDir"
        rm -r -- "$wallpaperEngineCheckTmpDir"
      '';
  });
  pensoDock = pkgs.callPackage ./penso-dock/package.nix {};
  swaynotificationcenterSlide = pkgs.callPackage ./swaynotificationcenter/package.nix {};
  waycal = pkgs.callPackage ./waycal/package.nix {};
  xwaylandSatellite = pkgs.xwayland-satellite;
  wivrnNvenc = pkgs.callPackage ./wivrn/package.nix {cudaSupport = true;};
}
