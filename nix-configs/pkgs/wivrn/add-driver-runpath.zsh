setopt nonomatch

driverLib="$1/lib"
for f in "$out"/bin/.wivrn-server-wrapped "$out"/lib/wivrn/*.so*; do
  if [ -f "$f" ] && patchelf --print-rpath "$f" >/dev/null 2>&1; then
    patchelf --add-rpath "$driverLib" "$f"
  fi
done
