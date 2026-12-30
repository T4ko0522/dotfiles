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

    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel";

    proton-nix = {
      url = "github:akazdayo/proton-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    playwright-cli = {
      url = "github:KennethHoff/playwright-cli-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vite-plus = {
      url = "github:x-ryoppippi/nix-vite-plus";
      inputs.nixpkgs.follows = "nixpkgs";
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
        nixpkgs-ci.follows = "nixpkgs";
        nixpkgs-packages.follows = "nixpkgs";
        home-manager.follows = "home-manager";
        nix-darwin.follows = "nix-darwin";
      };
    };

    nixvim = {
      url = "github:nix-community/nixvim/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nib = {
      url = "github:manic-systems/nib";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    handy.url = "github:cjpais/Handy";

    keyveil = {
      url = "github:T4ko0522/keyveil";
      inputs = {
        # Pinentry が照合する gpg-agent の実体を NixOS 側と揃える。
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    vicinae.url = "github:vicinaehq/vicinae";

    arto.url = "github:arto-app/Arto";

    inir = {
      url = "github:snowarch/inir/496f1a22343da9b2b9927a65b1b850eb8eacb74d";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    linux-wallpaperengine.url = "git+https://github.com/T4ko0522/linux-wallpaperengine.git?ref=main&submodules=1";

    serpantinum.url = "github:ilyamiro/serpantinum/cdcef2ff28e587abc2a79efdc56fd386471b4068";

    dux-shell.url = "github:duxlabs-dev/dux-shell/stable";

    llm-agents.url = "github:numtide/llm-agents.nix";

    personal-skills = {
      url = "github:T4ko0522/skills";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux";

    yutakobayashi-nur = {
      url = "github:yutakobayashidev/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nani-translate-linux = {
      url = "git+https://github.com/zunoser/nani-translate-linux.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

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
      nib,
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
      playwright-cli,
      vite-plus,
      yutakobayashi-nur,
      zen-browser,
      ...
    }:
    let
      system = "x86_64-linux";
      systems = [
        system
        "aarch64-darwin"
      ];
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
          nib
          nixcord
          nixpkgs
          nixvim
          personal-skills
          playwright-cli
          serpantinum
          dux-shell
          spotify-cli
          system
          vicinae
          vite-plus
          zen-browser
          ;
        # 上流の packages は全項目を絞り込む際にほかのツールのソースも取得する。
        codexbar = yutakobayashi-nur.legacyPackages.${system}.codexbar-waybar;
        lanzabooteModule = lanzaboote.nixosModules.lanzaboote;
        kernelPackages = nix-cachyos-kernel.legacyPackages.${system}.linuxPackages-cachyos-latest;
        protonPackages = proton-nix.packages.${system};
      };

      mkMacos = import ./nix-configs/lib/mk-macos.nix {
        inherit
          agenix
          agenix-rekey
          arto
          homebrew-cask
          homebrew-core
          llm-agents
          nib
          nix-darwin
          nix-homebrew
          nixpkgs
          personal-skills
          playwright-cli
          vite-plus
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
      packages = nixpkgs.lib.genAttrs systems (platform: {
        nib = nib.packages.${platform}.default;
      });

      agenix-rekey = agenix-rekey.configure {
        userFlake = self;
        nixosConfigurations = { inherit laptop desktop; };
        inherit (self) darwinConfigurations;
        collectHomeManagerConfigurations = false;
        inherit systems;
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
