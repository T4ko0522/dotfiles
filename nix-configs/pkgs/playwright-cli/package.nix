{
  lib,
  playwright,
  stdenv,
}:
let
  inherit (stdenv.hostPlatform) system;
  browserPkgs = playwright.inputs.nixpkgs.legacyPackages.${system}.extend (
    _: prev: {
      libjxl = prev.libjxl.overrideAttrs (old: {
        # Upstream WebKit clears postInstall but retains the benchmark output.
        preFixup = (old.preFixup or "") + ''
          moveToOutput "bin/benchmark_xl" "$benchmark"
        '';
      });
    }
  );
  playwrightPackages = import "${playwright}/packages.nix" { pkgs = browserPkgs; };
in
# Upstream injects --browser into commands that reject it (eval, close, etc.).
playwrightPackages.playwright-cli.overrideAttrs (
  old:
  let
    browserFlag = "--browser chromium";
    browserEnv = "export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1";
  in
  assert lib.hasInfix browserFlag old.postFixup;
  assert lib.hasInfix browserEnv old.postFixup;
  {
    postFixup =
      lib.replaceStrings
        [ browserFlag browserEnv ]
        [
          ""
          (
            browserEnv
            + ''
              export PLAYWRIGHT_MCP_BROWSER="\''${PLAYWRIGHT_MCP_BROWSER:-chromium}"
            ''
          )
        ]
        old.postFixup;
  }
)
