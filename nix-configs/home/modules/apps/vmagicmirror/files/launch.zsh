if [ ! -f "$vmagicmirror_executable" ]; then
  echo "VMagicMirror is not installed in $WINEPREFIX." >&2
  echo "Expected executable: $vmagicmirror_executable" >&2
  exit 1
fi

exec "$vmagicmirror_wine" "$vmagicmirror_executable" "$@"
