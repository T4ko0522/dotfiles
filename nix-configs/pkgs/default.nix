{ pkgs, playwright }:
{
  lineSeedJp = pkgs.callPackage ./line-seed-jp/package.nix { };
  playwrightCli = pkgs.callPackage ./playwright-cli/package.nix { inherit playwright; };
  vimdocJa = pkgs.callPackage ./vim-plugins/vimdoc-ja/package.nix { };
  vitePlus = pkgs.callPackage ./vite-plus/package.nix { };
  winresizer = pkgs.callPackage ./vim-plugins/winresizer/package.nix { };
}
