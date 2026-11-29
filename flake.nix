{
  description = "Dotfiles managed NixOS and macOS configuration";

  # Flake settings must be literal; check-binary-caches.sh checks the shared data.
  nixConfig = {
    extra-substituters = [
      "https://nix.t4ko.pet"
      "https://vicinae.cachix.org"
      "https://cache.numtide.com"
      "https://codex-desktop-linux.cachix.org"
      "https://noctalia.cachix.org"
      "https://nix-community.cachix.org"
      "https://handy-computer.cachix.org"
      "https://cache.lantian.pub/lantian"
      "https://arto.cachix.org"
      "https://halfwhey.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix.t4ko.pet-1:0eRO18L1/5diWYWboKKPTejQGhGCHNITwELiUaX7Kps="
      "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "codex-desktop-linux.cachix.org-1:nX/xy6AdK9hQE24A8ALGjkCKj2ObFmcnemiL5Cid4nk="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "handy-computer.cachix.org-1:Sihzctn6DC0CJM5QeL+9nBEL3CL8c33m777C+eIv748="
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      "arto.cachix.org-1:yaH0JQomRJTosIcTh2xZPKBEny41D7h6QUePYQzWYqc="
      "halfwhey.cachix.org-1:6PtY2HXdJg8gVVe/uyWGqeWXg1cjfQEIi514Gsk4EeI="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/2294a3b7da84c589792b586e66d9989400977977";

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
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim.url = "github:nix-community/nixvim/nixos-26.05";

    vial-qmk = {
      url = "git+https://github.com/vial-kb/vial-qmk?submodules=1";
      flake = false;
    };

    handy.url = "github:cjpais/Handy";

    vicinae.url = "github:vicinaehq/vicinae";

    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    arto.url = "github:arto-app/Arto";

    inir.url = "github:snowarch/inir";

    linux-wallpaperengine.url = "git+https://github.com/T4ko0522/linux-wallpaperengine.git?ref=main&submodules=1";

    serpantinum.url = "github:ilyamiro/serpantinum";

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

  outputs = {
    nix-cachyos-kernel,
    nixpkgs,
    nixpkgs-darwin,
    nix-darwin,
    nix-homebrew,
    homebrew-core,
    homebrew-cask,
    home-manager,
    handy,
    nixvim,
    vial-qmk,
    vicinae,
    noctalia,
    arto,
    inir,
    linux-wallpaperengine,
    serpantinum,
    lanzaboote,
    llm-agents,
    nani-translate-linux,
    spotify-cli,
    codex-desktop-linux,
    personal-skills,
    playwright,
    ...
  }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    # Upstream injects --browser into commands that reject it (eval, close, etc.).
    playwrightCliFor = system: let
      browserPkgs = playwright.inputs.nixpkgs.legacyPackages.${system}.extend (_: prev: {
        libjxl = prev.libjxl.overrideAttrs (old: {
          # Upstream WebKit clears postInstall but retains the benchmark output.
          preFixup =
            (old.preFixup or "")
            + ''
              moveToOutput "bin/benchmark_xl" "$benchmark"
            '';
        });
      });
      playwrightPackages = import "${playwright}/packages.nix" {pkgs = browserPkgs;};
    in
      playwrightPackages.playwright-cli.overrideAttrs (old: let
        browserFlag = "--browser chromium";
        browserEnv = "export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1";
      in
        assert nixpkgs.lib.hasInfix browserFlag old.postFixup;
        assert nixpkgs.lib.hasInfix browserEnv old.postFixup; {
          postFixup =
            nixpkgs.lib.replaceStrings
            [browserFlag browserEnv]
            [
              ""
              (browserEnv
                + ''

                  export PLAYWRIGHT_MCP_BROWSER="\''${PLAYWRIGHT_MCP_BROWSER:-chromium}"
                '')
            ]
            old.postFixup;
        });
    keyboardLayout = {
      xkbLayout = "jp";
      xkbModel = "jp106";
      xkbOptions = "caps:none";
      consoleKeyMap = "jp106";
      fcitxLayout = "jp";
    };

    mkNixos = import ./nix-configs/lib/mk-nixos.nix {
      inherit
        arto
        codex-desktop-linux
        home-manager
        handy
        inir
        linux-wallpaperengine
        llm-agents
        nani-translate-linux
        noctalia
        nixpkgs
        nixvim
        personal-skills
        playwrightCliFor
        serpantinum
        spotify-cli
        system
        vicinae
        ;
      lanzabooteModule = lanzaboote.nixosModules.lanzaboote;
      kernelPackages = nix-cachyos-kernel.legacyPackages.${system}.linuxPackages-cachyos-rc;
    };

    mkMacos = import ./nix-configs/lib/mk-macos.nix {
      inherit
        arto
        home-manager
        homebrew-cask
        homebrew-core
        llm-agents
        nix-darwin
        nix-homebrew
        personal-skills
        playwrightCliFor
        ;
      system = "aarch64-darwin";
    };

    laptop = mkNixos {
      configuration = ./nix-configs/hosts/laptop;
      homeConfiguration = ./nix-configs/hosts/laptop/home.nix;
      inherit keyboardLayout;
    };
    desktop = mkNixos {
      configuration = ./nix-configs/hosts/desktop;
      homeConfiguration = ./nix-configs/hosts/desktop/home.nix;
      inherit keyboardLayout;
    };
  in {
    darwinConfigurations.macmini = mkMacos {
      configuration = ./nix-configs/hosts/macmini;
      homeConfiguration = ./nix-configs/hosts/macmini/home.nix;
    };

    nixosConfigurations = {
      inherit laptop desktop;
      default = laptop;
    };

    devShells.aarch64-darwin.default = let
      darwinPkgs = nixpkgs-darwin.legacyPackages.aarch64-darwin;
    in
      darwinPkgs.mkShell {
        packages = with darwinPkgs; [alejandra deadnix git statix];
      };

    devShells.${system} = {
      default = pkgs.mkShell {
        packages = with pkgs; [
          avrdude
          dfu-util
          gcc-arm-embedded
          git
          git-secrets
          gnumake
          qmk
          unzip
        ];

        VIAL_QMK_SRC = "${vial-qmk}";
      };
    };
  };
}
