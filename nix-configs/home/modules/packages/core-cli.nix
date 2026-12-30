{ pkgs, ... }: {
  home.packages = with pkgs; [
    alejandra
    fastfetch
    fd
    jq
    lazygit
    peco
    tree-sitter
    yazi
  ];
}
