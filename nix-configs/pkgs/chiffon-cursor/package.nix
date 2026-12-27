{
  pkgs,
  lib,
  ...
}:
let
  # --- 1. 設定: マッピング定義 ---
  # 日本語のファイル名の一部 (key) と、X11のカーソル名リスト (value)
  # リストの先頭が実ファイル名、2番目以降がシンボリックリンクになります
  cursorMap = {
    "通常(ピンク)" = [
      "left_ptr"
      "default"
      "arrow"
    ];
    "リンク" = [
      "hand2"
      "pointer"
      "hand"
      "link"
    ];
    "テキスト" = [
      "xterm"
      "text"
    ];
    "待ち" = [
      "watch"
      "wait"
    ];
    "移動" = [
      "fleur"
      "move"
    ];
    "左右" = [
      "sb_h_double_arrow"
      "h_double_arrow"
      "size_hor"
    ];
    "上下" = [
      "sb_v_double_arrow"
      "v_double_arrow"
      "size_ver"
    ];
    "斜めに拡大・縮小1" = [
      "bd_double_arrow"
      "size_fdiag"
    ];
    "斜めに拡大・縮小2" = [
      "fd_double_arrow"
      "size_bdiag"
    ];
    "ヘルプ" = [
      "question_arrow"
      "help"
    ];
    "利用不可" = [
      "crossed_circle"
      "not-allowed"
    ];
    "ペン" = [ "pencil" ];
  };

  themeName = "Chiffon";
  installScript = pkgs.writeText "chiffon-cursor-install.zsh" (
    lib.replaceStrings
      [ "@themeName@" "@cursorCommands@" ]
      [
        themeName
        (lib.concatStringsSep "\n" (
          lib.mapAttrsToList (
            key: names:
            let
              primary = builtins.head names;
              aliases = builtins.tail names;
            in
            lib.replaceStrings
              [ "@key@" "@primary@" "@aliases@" ]
              [
                key
                primary
                (lib.concatMapStringsSep "\n" (alias: ''ln -sf "${primary}" "$cursorDir/${alias}"'') aliases)
              ]
              (builtins.readFile ./convert-cursor.zsh)
          ) cursorMap
        ))
      ]
      (builtins.readFile ./install.zsh)
  );
in
pkgs.stdenv.mkDerivation {
  name = "chiffon-cursor-theme";

  # --- 2. ソースの取得 ---
  src = ./files/Chiffon_Cursor.zip;

  # ビルドに必要なツール
  nativeBuildInputs = with pkgs; [
    libarchive
    win2xcur
  ];

  # ZIP 内の日本語ファイル名は CP932 で格納されている。
  unpackCmd = ''LC_ALL=C.UTF-8 bsdtar --options zip:hdrcharset=CP932 -xf "$curSrc"'';

  # --- 3. インストールフェーズ (変換スクリプトの本体) ---
  installPhase = ''
    ${pkgs.zsh}/bin/zsh -fe ${installScript}
  '';
}
