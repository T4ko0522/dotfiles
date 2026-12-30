{
  agenix,
  agenix-rekey,
  arto,
  codex-desktop-linux,
  dux-shell,
  home-manager,
  handy,
  inir,
  keyveil,
  kernelPackages,
  linux-wallpaperengine,
  llm-agents,
  lanzabooteModule,
  nani-translate-linux,
  nib,
  nixcord,
  nixpkgs,
  nixvim,
  personal-skills,
  playwright,
  protonPackages,
  serpantinum,
  spotify-cli,
  system,
  vicinae,
  zen-browser,
}:
{
  configuration,
  editor ? "zeditor --wait",
  homeConfiguration,
  homeDirectory ? "/home/${username}",
  dotfilesPath ? "${homeDirectory}/dotfiles",
  keyboardLayout,
  userExtraGroups ? [
    "audio"
    "input"
    "networkmanager"
    "plugdev"
    "wheel"
  ],
  username ? "t4ko",
}:
nixpkgs.lib.nixosSystem {
  inherit system;
  specialArgs = {
    inherit
      dotfilesPath
      homeDirectory
      kernelPackages
      keyboardLayout
      lanzabooteModule
      protonPackages
      userExtraGroups
      username
      ;
  };
  modules = [
    agenix.nixosModules.default
    agenix-rekey.nixosModules.default
    ./secrets.nix
    home-manager.nixosModules.home-manager
    keyveil.nixosModules.default
    configuration
    vicinae.nixosModules.default
    (
      { pkgs, utils, ... }:
      let
        localPackages =
          (import ../pkgs { inherit pkgs playwright; })
          // import ../pkgs/linux.nix {
            inherit pkgs spotify-cli;
            codexDesktopBasePackage = codex-desktop-linux.packages.${system}.codex-desktop;
            inirPackage = inir.packages.${system}.default;
            duxCommon = dux-shell.inputs.dank-qml-common;
            duxShellPackage = dux-shell.packages.${system}.default;
            duxPkgs = dux-shell.inputs.nixpkgs.legacyPackages.${system};
            serpantinumPackage = serpantinum.packages.${system}.default;
            linuxWallpaperenginePackage = linux-wallpaperengine.packages.${system}.default;
            vicinaePackage = vicinae.packages.${system}.default;
            vicinaeExtensionLib = vicinae.lib.${system};
          };
      in
      {
        _module.args.localPackages = localPackages;
        # 入力サーバーのためだけにパッチ未適用の Vicinae をもう一度ビルドしない。
        programs.vicinae.input-server.package = localPackages.vicinae;
        home-manager = {
          useGlobalPkgs = true;
          useUserPackages = true;
          extraSpecialArgs = {
            agenixRekey = agenix-rekey.packages.${system}.default;
            nibPackages = nib.packages.${system};
            inherit
              arto
              dotfilesPath
              editor
              handy
              homeDirectory
              keyboardLayout
              llm-agents
              localPackages
              personal-skills
              username
              ;
          };
          sharedModules = [
            keyveil.homeManagerModules.default
            nixcord.homeModules.nixcord
            nixvim.homeModules.nixvim
            vicinae.homeManagerModules.default
            codex-desktop-linux.homeManagerModules.default
            nani-translate-linux.homeManagerModules.default
            zen-browser.homeModules.beta
          ];
          users.${username} = import homeConfiguration;
        };

        systemd.services."home-manager-${utils.escapeSystemdPath username}" = {
          # ログイン前の dconf が一時 D-Bus 上で gvfsd-fuse を起動するのを防ぐ。
          environment.GIO_USE_VFS = "local";

          # 公開鍵の取り込みで起動した keyboxd だけを終了し、セッション側は残す。
          # 既存の keyboxd を再利用した場合は対象がないため、終了コードを無視する。
          serviceConfig.ExecStartPost = "-${pkgs.procps}/bin/pkill --exact --cgroup /system.slice/%n keyboxd";
        };
      }
    )
  ];
}
