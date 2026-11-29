if [[ ! -d /Applications/Raycast.app ]]; then
  echo "Raycast is not installed yet. Run sudo darwin-rebuild switch --flake ~/dotfiles#macmini --option accept-flake-config true first." >&2
  exit 1
fi
if [[ ! -t 0 ]]; then
  echo "Run raycast-setup in a terminal to complete Raycast's installation prompts." >&2
  exit 1
fi

echo "Install each extension in Raycast, then return here and press Enter."
for ((index = 1; index <= ${#extension_names}; index++)); do
  echo "${extension_names[index]}"
  /usr/bin/open "${extension_urls[index]}"
  printf 'Press Enter after installation (Ctrl+C to stop): '
  read -r REPLY
done

echo "ghq: set GHQ_ROOT_PATH to $ghq_root_path and Editor to Zed."
echo "Launcher: Include Files in Root Search = $search_files_in_root."
echo "Clipboard History: Enabled = $clipboard_monitoring."
echo "Clipboard History: keep password managers excluded; add Proton Pass to Disabled Applications."
