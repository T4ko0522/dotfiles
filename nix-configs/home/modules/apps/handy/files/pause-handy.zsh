game_scope=$1
# niri から直接起動された Handy も同時に停止する。
systemctl --user stop handy.service 'app-niri-handy-*.scope'
while true; do
  scopes=( ${~game_scope}(N) )
  (( ${#scopes} )) || break
  sleep 1
done
systemctl --user start handy.service
