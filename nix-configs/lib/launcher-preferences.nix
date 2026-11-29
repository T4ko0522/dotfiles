{ homeDirectory }: {
  ghqRootPath = "${homeDirectory}/Project";
  searchFilesInRoot = true;
  clipboard = {
    monitoring = true;
    ignorePasswords = true;
  };
}
