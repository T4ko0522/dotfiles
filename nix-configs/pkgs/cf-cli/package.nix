{
  autoPatchelfHook,
  buildNpmPackage,
  fetchurl,
  jq,
  lib,
  nodejs_22,
  stdenv,
}:
buildNpmPackage rec {
  pname = "cf-cli";
  version = "1.1.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/cf/-/cf-${version}.tgz";
    hash = "sha512-c271h/ZYq/icFbb2SieCNHlY17VQWrMXHntX8lYyMTvGpL04E6MS29wRGYoq4Jm1VObW/xFMGM18a9Yp+MIgQA==";
  };

  nodejs = nodejs_22;
  npmDepsHash = "sha256-9Skcpap8yb//tcmIZG3SBH/8a2ckXhACY95XKe5S1+w=";
  dontNpmBuild = true;
  # workerd resolves its optional binary at runtime; its installer executes it
  # before autoPatchelfHook can fix the Linux interpreter.
  npmRebuildFlags = [ "--ignore-scripts" ];

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  postPatch = ''
    # The npm release is already built; lock only its runtime dependencies.
    ${lib.getExe jq} 'del(.devDependencies)' package.json > package.json.tmp
    mv package.json.tmp package.json
    cp ${./package-lock.json} package-lock.json
  '';

  # npm installs both sharp variants. Only glibc binaries belong in the NixOS output.
  postInstall = lib.optionalString stdenv.hostPlatform.isGnu ''
    rm -rf "$out/lib/node_modules/cf/node_modules/@img"/sharp*-linuxmusl-*
  '';

  meta = {
    description = "Cloudflare command-line interface";
    homepage = "https://github.com/cloudflare/cf";
    license = with lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "cf";
    platforms = [
      "x86_64-linux"
      "aarch64-darwin"
    ];
  };
}
