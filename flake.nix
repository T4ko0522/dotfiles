{
  description = "Dotfiles managed NixOS and macOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix-rekey = {
      url = "github:oddlama/agenix-rekey";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel";

    proton-nix = {
      url = "github:akazdayo/proton-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    playwright = {
      url = "github:halfwhey/nix-playwright-nightly";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    nix-homebrew = {
      url = "github:zhaofengli/nix-homebrew";
      # Keep the package version in mk-macos.nix in sync with this tag.
      inputs.brew-src.url = "github:Homebrew/brew/7.0.11";
    };

    homebrew-core = {
      url = "github:Homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:Homebrew/homebrew-cask";
      flake = false;
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager-darwin = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    nixcord = {
      url = "github:4evy/nixcord";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        nixpkgs-packages.follows = "nixpkgs-unstable";
        home-manager.follows = "home-manager";
      };
    };

    nixvim = {
      url = "github:nix-community/nixvim/main";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    handy.url = "github:cjpais/Handy";

    keyveil = {
      url = "github:T4ko0522/keyveil";
      # Pinentry が照合する gpg-agent の実体を NixOS 側と揃える。
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs-unstable";
        home-manager.follows = "home-manager";
      };
    };

    vicinae.url = "github:vicinaehq/vicinae";

    arto.url = "github:arto-app/Arto";

    inir.url = "github:snowarch/inir/496f1a22343da9b2b9927a65b1b850eb8eacb74d";

    linux-wallpaperengine.url = "git+https://github.com/T4ko0522/linux-wallpaperengine.git?ref=main&submodules=1";

    serpantinum.url = "github:ilyamiro/serpantinum/cdcef2ff28e587abc2a79efdc56fd386471b4068";

    dux-shell.url = "github:duxlabs-dev/dux-shell/stable";

    llm-agents.url = "github:numtide/llm-agents.nix";

    personal-skills = {
      url = "github:T4ko0522/skills";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux";

    nani-translate-linux.url = "git+https://github.com/zunoser/nani-translate-linux.git";

    spotify-cli = {
      url = "github:T4ko0522/spotify-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      agenix,
      agenix-rekey,
      disko,
      nix-cachyos-kernel,
      proton-nix,
      nixpkgs,
      nix-darwin,
      nix-homebrew,
      homebrew-core,
      homebrew-cask,
      home-manager,
      home-manager-darwin,
      handy,
      keyveil,
      nixcord,
      nixpkgs-unstable,
      nixvim,
      vicinae,
      arto,
      inir,
      linux-wallpaperengine,
      serpantinum,
      dux-shell,
      lanzaboote,
      llm-agents,
      nani-translate-linux,
      spotify-cli,
      codex-desktop-linux,
      personal-skills,
      playwright,
      zen-browser,
      ...
    }:
    let
      system = "x86_64-linux";
      unstablePkgs = nixpkgs-unstable.legacyPackages.${system};
      keyboardLayout = {
        xkbLayout = "jp";
        xkbModel = "jp106";
        xkbOptions = "caps:none";
        consoleKeyMap = "jp106";
        fcitxLayout = "jp";
      };

      mkNixos = import ./nix-configs/lib/mk-nixos.nix {
        inherit
          agenix
          agenix-rekey
          arto
          codex-desktop-linux
          home-manager
          handy
          keyveil
          inir
          linux-wallpaperengine
          llm-agents
          nani-translate-linux
          nixcord
          nixpkgs
          nixvim
          personal-skills
          playwright
          serpantinum
          dux-shell
          spotify-cli
          system
          unstablePkgs
          vicinae
          zen-browser
          ;
        lanzabooteModule = lanzaboote.nixosModules.lanzaboote;
        kernelPackages = nix-cachyos-kernel.legacyPackages.${system}.linuxPackages-cachyos-latest;
        protonPackages = proton-nix.packages.${system};
        vesktopPackage = unstablePkgs.vesktop;
      };

      mkMacos = import ./nix-configs/lib/mk-macos.nix {
        inherit
          agenix
          agenix-rekey
          arto
          homebrew-cask
          homebrew-core
          llm-agents
          nix-darwin
          nix-homebrew
          nixpkgs-unstable
          personal-skills
          playwright
          ;
        home-manager = home-manager-darwin;
        system = "aarch64-darwin";
      };

      laptop = mkNixos {
        configuration = ./nix-configs/hosts/laptop;
        homeConfiguration = ./nix-configs/hosts/laptop/home.nix;
        inherit keyboardLayout;
      };
      desktop = mkNixos {
        configuration = {
          imports = [
            disko.nixosModules.disko
            ./nix-configs/hosts/desktop
          ];
        };
        homeConfiguration = ./nix-configs/hosts/desktop/home.nix;
        inherit keyboardLayout;
      };
    in
    {
      agenix-rekey = agenix-rekey.configure {
        userFlake = self;
        nixosConfigurations = { inherit laptop desktop; };
        inherit (self) darwinConfigurations;
        collectHomeManagerConfigurations = false;
        systems = [
          system
          "aarch64-darwin"
        ];
        agePackage = pkgs: pkgs.age;
        # YubiKey のシリアル番号を含む識別情報は Git 管理外に置く。
        extraDecryptionArgs = [
          "-i"
          "keys/yubikey-identities.txt"
        ];
      };

      darwinConfigurations.macmini = mkMacos {
        configuration = ./nix-configs/hosts/macmini;
        homeConfiguration = ./nix-configs/hosts/macmini/home.nix;
      };

      nixosConfigurations = {
        inherit laptop desktop;
        default = laptop;
      };
    };
}
