{ fetchurl, stdenvNoCC }:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "dwproton";
  version = "11.0-20";

  src = fetchurl {
    url = "https://github.com/dawn-winery/dwproton-mirror/releases/download/dwproton-${finalAttrs.version}/dwproton-${finalAttrs.version}-x86_64.tar.xz";
    hash = "sha256-FmdHp5LhgDDHYp2V8GN+4PB+Rn5SKQyvyFjXE9bl2TQ=";
  };

  # Steam Linux Runtime が読み込む配布済みのバイナリをそのまま使う。
  dontFixup = true;
  installPhase = ''
    cp -a . "$out"
  '';

  meta.platforms = [ "x86_64-linux" ];
})
