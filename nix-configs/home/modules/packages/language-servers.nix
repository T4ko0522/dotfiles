{
  lib,
  nibPackages,
  pkgs,
  ...
}:
{
  home.packages = with pkgs; [
    basedpyright
    bash-language-server
    biome
    clang-tools
    docker-compose-language-service
    dockerfile-language-server
    gofumpt
    gopls
    gotools
    lua-language-server
    marksman
    nibPackages.default
    nixfmt
    prettier
    pyright
    ruff
    # Prefer the standalone server over the rustup proxy in the user profile.
    (lib.hiPrio rust-analyzer)
    stylua
    svelte-language-server
    taplo
    tailwindcss-language-server
    terraform-ls
    vscode-langservers-extracted
    vtsls
    zls
  ];
}
