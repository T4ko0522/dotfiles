{ pkgs, playwright }:
{
  cfCli = pkgs.callPackage ./cf-cli/package.nix { };
  codexPetReimu = pkgs.callPackage ./codex-pets/reimu.nix { };
  copilotLua = pkgs.callPackage ./vim-plugins/copilot-lua/package.nix { };
  lineSeedJp = pkgs.callPackage ./line-seed-jp/package.nix { };
  playwrightCli = pkgs.callPackage ./playwright-cli/package.nix { inherit playwright; };
  vimdocJa = pkgs.callPackage ./vim-plugins/vimdoc-ja/package.nix { };
  vitePlus = pkgs.callPackage ./vite-plus/package.nix { };
  winresizer = pkgs.callPackage ./vim-plugins/winresizer/package.nix { };
}
