{ pkgs }:
{
  lineSeedJp = pkgs.callPackage ./line-seed-jp/package.nix { };
  vimdocJa = pkgs.callPackage ./vim-plugins/vimdoc-ja/package.nix { };
  winresizer = pkgs.callPackage ./vim-plugins/winresizer/package.nix { };
}
