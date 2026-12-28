{
  codexDesktopBasePackage,
  duxCommon,
  duxShellPackage,
  duxPkgs,
  serpantinumPackage,
  inirPackage,
  linuxWallpaperenginePackage,
  pkgs,
  spotify-cli,
  vicinaeExtensionLib,
  vicinaePackage,
}:
let
  serpantinum = serpantinumPackage.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./serpantinum/spectrum.patch ];
  });
  # The upstream CLI test takes sudachi-rs as a package argument.
  sudachiRs = (pkgs.sudachi-rs.override { sudachi-rs = sudachiRs; }).overrideAttrs (old: {
    # Cargo puts each test executable in its own directory. Load the test
    # plugins from the shared profile directory instead of looking beside it.
    preCheck = (old.preCheck or "") + ''
      cargo build --offline --target ${pkgs.stdenv.hostPlatform.rust.rustcTarget} --profile "$cargoCheckType" \
        -p default_input_text -p simple_oov -p join_numeric -p join_katakana_oov
      substituteInPlace sudachi/tests/resources/sudachi.json --replace-fail '$exe/' "$PWD/$releaseDir/"
    '';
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
  dwproton = pkgs.callPackage ./dwproton/package.nix { };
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
    duxQtImageFormats = duxPkgs.qt6.qtimageformats;
    duxQtMultimedia = duxPkgs.qt6.qtmultimedia;
  };
  inherit serpantinum;
  codexbar = pkgs.callPackage ./codexbar/package.nix { };
  inir = pkgs.callPackage ./inir/package.nix { inherit inirPackage; };
  linuxWallpaperengine = linuxWallpaperenginePackage;
  niriWithDiagnostics = pkgs.callPackage ./niri-with-diagnostics/package.nix { };
  pensoDock = pkgs.callPackage ./penso-dock/package.nix { };
  protonVpn = pkgs.proton-vpn.overridePythonAttrs (_: {
    # The Python metadata check looks up the installed distribution by pname.
    pname = "proton-vpn-gtk-app";
  });
  spotifyCli = pkgs.callPackage "${spotify-cli}/package.nix" {
    # Spotify CLI still requests the Go 1.25 builder, which nixpkgs 27.05 removed.
    buildGo125Module = pkgs.buildGoModule;
  };
  inherit sudachiRs;
  vicinae = pkgs.callPackage ./vicinae/package.nix { basePackage = vicinaePackage; };
  vicinaeExtensions = import ./vicinae-extensions {
    inherit pkgs;
    inherit (vicinaeExtensionLib) mkRayCastExtension mkVicinaeExtension;
  };
  xwaylandSatellite = pkgs.xwayland-satellite;
  wivrnNvenc = pkgs.callPackage ./wivrn/package.nix { cudaSupport = true; };
}
