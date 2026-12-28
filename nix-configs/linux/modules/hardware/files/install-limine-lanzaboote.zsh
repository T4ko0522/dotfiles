export LC_ALL=C

fail() {
  printf 'Limine: %s\n' "$*" >&2
  exit 1
}

partition=$(findmnt --mountpoint "$esp" --noheadings --output SOURCE) || fail "$esp is not mounted"
[[ $(findmnt --mountpoint "$esp" --noheadings --output FSTYPE) == vfat ]] || fail "$esp is not a FAT ESP"
exec 9>/run/lock/install-limine-lanzaboote.lock
flock 9

profiles=/nix/var/nix/profiles
entry_pattern='^nixos-generation-([0-9]+)(-specialisation-([[:alnum:]_.-]+))?-[a-z2-7]{52}\.efi$'

needs_menu_refresh() {
  local uki profile removed=0 booted=0
  for uki in "$esp"/EFI/Linux/nixos-generation-*.efi(N.); do
    [[ ${uki:t} =~ $entry_pattern ]] || continue
    profile=$profiles/system-$match[1]-link
    if [[ ! -L $profile ]]; then
      removed=1
    elif [[ $profile -ef /run/booted-system ]]; then
      booted=1
    fi
  done
  # If nh removed the booted generation's link, defer automatic EFI cleanup until after reboot.
  (( removed && booted ))
}

# Lanzaboote manages EFI/Linux and EFI/nixos, but not systemd-boot's old Type #1 entries.
prune_legacy_entries() {
  local -a configs=("$esp"/loader/entries/nixos-*.conf(N.))
  (( ${#configs} )) || return 0
  local candidates name generation init kernel initrd
  candidates=$(bootctl --esp-path="$esp" --no-pager --json=short list |
    jq -r --arg dir "$esp/loader/entries/" '
      .[] | select(.type == "type1" and .isDefault == false and .isSelected == false)
      | select(.path == $dir + .id and .efi == null and .uki == null)
      | (.version | strings | capture("^(Generation )?(?<gen>[0-9]+)( NixOS |$)")) as $v
      | select(.id == "nixos-generation-\($v.gen).conf" or (.id | test("^nixos-[0-9a-f]{64}\\.conf$")))
      | select(.initrd | type == "array" and length == 1)
      | select([.linux, .initrd[0]] | all(type == "string" and test("^/EFI/nixos/[A-Za-z0-9._+-]+\\.efi$")))
      | ([.options] | flatten | map(strings) | join(" ")
         | capture("(^| )init=(?<init>/nix/store/[a-z0-9]{32}-nixos-system-[A-Za-z0-9._+-]+/init)( |$)")) as $os
      | [.id, $v.gen, $os.init, .linux, .initrd[0]] | @tsv
    ')
  [[ -n $candidates ]] || return 0
  while read -r name generation init kernel initrd; do
    [[ -L $profiles/system-$generation-link || -e $init || -e $esp$kernel || -e $esp$initrd ]] && continue
    rm -- "$esp/loader/entries/$name"
  done <<< "$candidates"
  sync -f "$esp"
}

if [[ $1 == --after-clean ]]; then
  # Avoid overwriting a different system staged for the next boot.
  [[ $profiles/system -ef /run/current-system ]] || exit 0
  if ! needs_menu_refresh; then
    prune_legacy_entries
    exit 0
  fi
  set -- "$profiles/system"
fi

"$lanzaboote_hook" "$@"
target=$(realpath -- "$1")
current=$(readlink "$profiles/system")
current=${current##*/}
typeset -A seen
entries=()

for uki in "$esp"/EFI/Linux/nixos-generation-*.efi(N); do
  name=${uki##*/}
  [[ $name =~ $entry_pattern ]] || continue
  generation=${match[1]}
  specialisation=${match[3]}
  system=$profiles/system-$generation-link
  if [[ -n $specialisation ]]; then
    system+=/specialisation/$specialisation
  fi
  [[ -e $system ]] || continue

  entry_id=$generation:$specialisation
  [[ -z ${seen[$entry_id]-} ]] || fail "multiple EFI images for $entry_id"
  seen[$entry_id]=1
  sbverify --cert "$cert" "$uki" >/dev/null
  entry_order=0
  [[ -z $specialisation ]] || entry_order=1
  entries+=("$generation $entry_order $name $system")
done

((${#entries[@]})) || fail 'no Lanzaboote EFI images found'
sorted_entries=$(printf '%s\n' "${entries[@]}" | sort -k1,1nr -k2,2n -k3,3)
menu=()
entry_number=0
default_entry=0
while read -r generation _ name system; do
  [[ $name =~ $entry_pattern ]]
  specialisation=${match[3]}
  menu+=("/NixOS generation $generation${specialisation:+ ($specialisation)}" '    protocol: efi' "    path: boot():/EFI/Linux/$name" '')
  ((entry_number += 1))
  if [[ $(realpath -e -- "$system") == "$target" ]] &&
    { ((default_entry == 0)) || [[ system-$generation-link == "$current" ]]; }; then
    default_entry=$entry_number
  fi
done <<< "$sorted_entries"
((default_entry > 0)) || fail 'no signed EFI image for the requested system'

destination=$esp/EFI/limine-lanzaboote
stage=$(mktemp -d "$esp/EFI/.limine-lanzaboote.XXXXXXXX")
trap 'if [[ -d $stage ]]; then rm -f -- "$stage/limine.conf" "$stage/BOOTX64.EFI" "$stage/unsigned.efi"; rmdir -- "$stage"; fi' EXIT

printf '%s\n' "timeout: $timeout" "default_entry: $default_entry" 'editor_enabled: no' '' "${menu[@]}" > "$stage/limine.conf"
checksum=$(b2sum < "$stage/limine.conf")
cat -- "$limine_efi" > "$stage/unsigned.efi"
limine enroll-config "$stage/unsigned.efi" "${checksum%% *}"
sbsign --key "$key" --cert "$cert" --output "$stage/BOOTX64.EFI" "$stage/unsigned.efi"
rm -- "$stage/unsigned.efi"
sbverify --cert "$cert" "$stage/BOOTX64.EFI" >/dev/null

# Publish the EFI application and its authenticated config together.
sync -f "$stage"
if [[ -d $destination ]]; then
  mv --exchange --no-copy -T -- "$stage" "$destination"
else
  mv -T -- "$stage" "$destination"
fi
sync -f "$destination"

if [[ ${NIXOS_INSTALL_BOOTLOADER:-0} == 1 ]]; then
  device=$(lsblk --nodeps --noheadings --output PKNAME,PARTN,PARTUUID "$partition")
  read -r disk partnum partuuid <<< "$device"
  [[ -n $disk && $partnum =~ ^[0-9]+$ && $partuuid =~ ^[[:xdigit:]-]{36}$ ]] || fail 'could not identify the GPT ESP'
  efi_path='\EFI\limine-lanzaboote\BOOTX64.EFI'
  efi_entries=$(efibootmgr --verbose)
  if ! grep -Fi "GPT,$partuuid," <<< "$efi_entries" | grep -Fi "$efi_path" >/dev/null; then
    efibootmgr --create --disk "/dev/$disk" --part "$partnum" --label 'Limine (Lanzaboote)' --loader "$efi_path"
  fi
fi

prune_legacy_entries
