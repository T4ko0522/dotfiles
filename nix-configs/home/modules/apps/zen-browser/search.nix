{
  default = "google";
  privateDefault = "ddg";
  force = true;

  engines = {
    ddg.definedAliases = [ "@ddg" ];

    "DuckDuckGo Lite".urls = [ { template = "https://lite.duckduckgo.com/lite/?q={searchTerms}"; } ];

    chatgpt = {
      name = "ChatGPT";
      definedAliases = [ "@chatgpt" ];
      urls = [ { template = "https://chatgpt.com/?q={searchTerms}"; } ];
    };

    claude = {
      name = "Claude";
      definedAliases = [ "@claude" ];
      urls = [ { template = "https://claude.ai/new?q={searchTerms}"; } ];
    };

    perplexity = {
      name = "Perplexity";
      definedAliases = [ "@perplexity" ];
      urls = [ { template = "https://www.perplexity.ai/search?q={searchTerms}"; } ];
    };

    nix-packages = {
      name = "Nix Packages";
      definedAliases = [ "@np" ];
      urls = [ { template = "https://search.nixos.org/packages?query={searchTerms}"; } ];
    };

    nixos-wiki = {
      name = "NixOS Wiki";
      definedAliases = [ "@nw" ];
      urls = [ { template = "https://wiki.nixos.org/w/index.php?search={searchTerms}"; } ];
    };

    nixos-options = {
      name = "NixOS Options";
      definedAliases = [ "@no" ];
      urls = [ { template = "https://search.nixos.org/options?channel=unstable&query={searchTerms}"; } ];
    };

    noogle = {
      name = "Noogle";
      definedAliases = [ "@noogle" ];
      urls = [ { template = "https://noogle.dev/q?term={searchTerms}"; } ];
    };

    crates-io = {
      name = "crates.io";
      definedAliases = [ "@crates" ];
      urls = [ { template = "https://crates.io/search?q={searchTerms}"; } ];
    };

    npm = {
      name = "npm";
      definedAliases = [ "@npm" ];
      urls = [ { template = "https://www.npmjs.com/search?q={searchTerms}"; } ];
    };

    pypi = {
      name = "PyPI";
      definedAliases = [ "@pypi" ];
      urls = [ { template = "https://pypi.org/search/?q={searchTerms}"; } ];
    };

    docs-rs = {
      name = "docs.rs";
      definedAliases = [ "@docs" ];
      urls = [ { template = "https://docs.rs/releases/search?query={searchTerms}"; } ];
    };

    grep-app = {
      name = "grep.app";
      definedAliases = [ "@grep" ];
      urls = [ { template = "https://grep.app/search?q={searchTerms}"; } ];
    };

    terraform-registry = {
      name = "Terraform Registry";
      definedAliases = [ "@tf" ];
      urls = [ { template = "https://registry.terraform.io/search/providers?q={searchTerms}"; } ];
    };
  };
}
