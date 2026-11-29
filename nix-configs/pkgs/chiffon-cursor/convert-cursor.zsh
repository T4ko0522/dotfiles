targetFile=$(find . -maxdepth 2 -name "*@key@*.ani" -o -name "*@key@*.cur" | head -n 1)

if [ -n "$targetFile" ]; then
  win2xcur "$targetFile" -o "$cursorDir/" >/dev/null
  originalBaseName=$(basename "$targetFile")
  generatedFile="$cursorDir/${originalBaseName%.*}"

  if [ -f "$generatedFile" ]; then
     mv "$generatedFile" "$cursorDir/@primary@"

     # シンボリックリンクの作成 (エイリアス)
     @aliases@
  else
     echo "    [Error] Output not found for $targetFile"
  fi
else
  echo "    [Skip] Source file for '@key@' not found."
fi
