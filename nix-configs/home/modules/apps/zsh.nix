{
  config,
  editor,
  lib,
  pkgs,
  ...
}:
{
  options.t4ko.zsh.extendedConfig.enable = lib.mkEnableOption "the workstation Zsh configuration";

  config =
    let
      extendedConfig = config.t4ko.zsh.extendedConfig.enable;
    in
    {
      xdg.configFile = lib.mkIf extendedConfig {
        "zsh/rc".source = ./zsh/files/rc;
        "zsh/starship-nix.toml".source = ./zsh/files/starship-nix.toml;
      };

      programs.zsh = {
        enable = true;
        dotDir = "${config.xdg.configHome}/zsh";
        defaultKeymap = "emacs";
        enableCompletion = false;

        history = {
          path =
            if extendedConfig then
              "${config.xdg.configHome}/zsh/.zsh_history"
            else
              "${config.xdg.stateHome}/zsh/history";
          size = 100000;
          save = 100000;
          extended = true;
          ignoreDups = true;
          ignoreAllDups = true;
          ignoreSpace = true;
          share = true;
          expireDuplicatesFirst = true;
        };

        sessionVariables = {
          MANPAGER = if extendedConfig then "nvim +Man!" else "less";
          LESSHISTFILE = "\${XDG_STATE_HOME:-$HOME/.local/state}/less/history";
          LISTMAX = "50";
        };

        envExtra =
          lib.optionalString (!pkgs.stdenv.hostPlatform.isDarwin) ''
            setopt no_global_rcs
          ''
          + ''
            export EDITOR="${editor}"
            export VISUAL="$EDITOR"
            export GIT_EDITOR="$EDITOR"

            path=("$HOME/.local/bin" "$HOME/.cargo/bin" $path)
          ''
          + lib.optionalString extendedConfig ''
            export ZRCDIR="$ZDOTDIR/rc"
            export LOCAL_ZSH_DIR="$HOME/.config/local/zsh"
          '';

        initContent = lib.mkIf extendedConfig (
          lib.mkMerge [
            (lib.mkOrder 560 ''
              fpath+=(${pkgs.zsh-completions}/share/zsh/site-functions)
            '')
            (lib.mkBefore (builtins.readFile ./zsh/files/ensure-zcompiled.zsh))
            ''
              fpath=("$ZRCDIR/functions" "$ZRCDIR/functions"/*(/N) $fpath)
              autoload -Uz "$ZRCDIR"/functions/*(-.N:t) "$ZRCDIR"/functions/**/*(-.N:t)

              source "$ZRCDIR/bindkey.zsh"
              source "$ZRCDIR/alias.zsh"
              source "$ZRCDIR/option.zsh"

              zstyle ':completion:*' matcher-list "" 'm:{[:lower:]}={[:upper:]}' '+m:{[:upper:]}={[:lower:]}'
              zstyle ':completion:*' format '%B%F{blue}%d%f%b'
              zstyle ':completion:*' group-name ""
              zstyle ':completion:*:default' menu select=2

              autoload -Uz run-help run-help-git run-help-openssl run-help-sudo
              autoload -Uz zmv
              umask 022

              ${builtins.readFile ./zsh/files/load-local.zsh}

              source ${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh
              source ${pkgs.zsh-autosuggestions}/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
              zstyle ':autocomplete:*' list-lines 10
              source ${pkgs.zsh-autocomplete}/share/zsh-autocomplete/zsh-autocomplete.plugin.zsh
            ''
          ]
        );
      };
    };
}
