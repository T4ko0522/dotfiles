{ pkgs, ... }: {
  home.packages = with pkgs; [
    alejandra
    fastfetch
    fd
    jq
    lazygit
    nil
    nixd
    peco
    tree-sitter
    yazi
  ];
}
