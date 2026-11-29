ourMonadoRev="$1"
theirMonadoRev=$(cat "$2/monado-rev")
if [ "$theirMonadoRev" != "$ourMonadoRev" ]; then
  echo "Our Monado source revision doesn't match CMakeLists.txt." >&2
  echo "  theirs: $theirMonadoRev" >&2
  echo "    ours: $ourMonadoRev" >&2
  exit 1
fi
