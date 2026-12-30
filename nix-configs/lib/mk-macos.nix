{
  agenix,
  agenix-rekey,
  arto,
  home-manager,
  homebrew-cask,
  homebrew-core,
  llm-agents,
  nib,
  nix-darwin,
  nix-homebrew,
  nixpkgs,
  personal-skills,
  playwright-cli,
  system,
  vite-plus,
}:
{
  configuration,
  dotfilesPath ? "${homeDirectory}/dotfiles",
  editor ? "zed --wait",
  homeConfiguration,
  homeDirectory ? "/Users/${username}",
  username ? "t4ko",
}:
nix-darwin.lib.darwinSystem {
  inherit system;
  specialArgs = {
    inherit
      dotfilesPath
      homeDirectory
      homebrew-cask
      homebrew-core
      username
      ;
  };
  modules = [
    agenix.darwinModules.default
    agenix-rekey.darwinModules.default
    ./secrets.nix
    configuration
    home-manager.darwinModules.home-manager
    nix-homebrew.darwinModules.nix-homebrew
    (
      {
        config,
        pkgs,
        ...
      }:
      {
        # cf is not packaged in nixpkgs-26.05-darwin.
        nixpkgs.overlays = [ (_final: _prev: { inherit (nixpkgs.legacyPackages.${system}) cf; }) ];
        # nix-homebrew derives its default version from its own lock file.
        nix-homebrew.package = nix-homebrew.inputs.brew-src // {
          name = "brew-7.0.11";
          version = "7.0.11";
        };
        home-manager = {
          useGlobalPkgs = true;
          useUserPackages = true;
          extraSpecialArgs = {
            agenixRekey = agenix-rekey.packages.${system}.default;
            nibPackages = nib.packages.${system};
            inherit
              arto
              editor
              homeDirectory
              llm-agents
              personal-skills
              playwright-cli
              username
              vite-plus
              ;
            inherit (config.t4ko) dotfilesPath;
            localPackages = import ../pkgs { inherit pkgs; };
          };
          users.${username} = import homeConfiguration;
        };
      }
    )
  ];
}
