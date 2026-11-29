# 出力先ディレクトリの作成
cursorDir=$out/share/icons/@themeName@/cursors
mkdir -p $cursorDir

# 作業用の一時ディレクトリを作成して展開
mkdir -p build_tmp
unar $src
mv ./"シフォン Cursor"/ ./build_tmp/
cd build_tmp

# Nix のマッピング定義から生成した変換処理を実行
# findコマンドを使ってファイル名の一部(key)に一致するファイルを探します
@cursorCommands@

# --- index.theme の生成 ---
echo "[Icon Theme]
Name=@themeName@
Comment=Converted from Windows Cursor via Nix
Inherits=core
" > $out/share/icons/@themeName@/index.theme
