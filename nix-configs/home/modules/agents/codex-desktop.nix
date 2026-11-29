{ localPackages, ... }: {
  programs.codexDesktopLinux = {
    enable = true;
    package = localPackages.codexDesktop;
  };

  home.file = {
    ".codex/pets/reimu/pet.json".source = "${localPackages.codexPetReimu}/pet.json";
    ".codex/pets/reimu/spritesheet.webp".source = "${localPackages.codexPetReimu}/spritesheet.webp";
  };
}
