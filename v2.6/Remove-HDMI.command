#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
cd "$(dirname "$0")"
fail(){ echo "$*" >&2; exit 1; }
field(){ diskutil info -plist "$1" | plutil -extract "$2" raw -o - -; }
clean(){
    local cfg="$1" before="$2" key path old
    plutil -lint "$cfg" >/dev/null
    if [[ -f "$before" ]]; then plutil -lint "$before" >/dev/null; fi
    for path in 'PciRoot(0x0)/Pci(0x2,0x0)' 'PciRoot(0x0)/Pci(0x1F,0x3)' 'PciRoot(0x0)/Pci(0x1f,0x3)'; do
        key="DeviceProperties.Add.$path.hda-gfx"
        old=$(plutil -extract "$key" raw -o - "$cfg" 2>/dev/null || true)
        [[ "$old" == b25ib2FyZC0xAA== ]] || continue
        if [[ -f "$before" ]] && plutil -extract "$key" xml1 -o - "$before" >/dev/null 2>&1; then continue; fi
        plutil -remove "$key" "$cfg"
        if [[ "$path" != *'0x2,0x0)'  ]] && plutil -extract "DeviceProperties.Add.$path" xml1 -o - "$cfg" | grep -x "<dict/>" >/dev/null; then
            plutil -remove "DeviceProperties.Add.$path" "$cfg"
        fi
    done
    plutil -lint "$cfg" >/dev/null
}
if [[ ${1:-} == check ]]; then
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    cp "$2" "$tmp/test.plist"
    clean "$tmp/test.plist" "${3:-/dev/null}"
    cat "$tmp/test.plist"; exit 0
fi
[[ $(uname -m) == x86_64 ]] || fail "Intel only."
case $(sw_vers -productVersion) in 15.*|26.*) ;; *) fail "Use Intel Tahoe or Sequoia.";; esac
if [[ ${1:-} == efi ]]; then
    [[ $EUID == 0 ]] || fail "Administrator access required."
    store=$(field / APFSPhysicalStores.0.APFSPhysicalStore)
    if field / APFSPhysicalStores.1.APFSPhysicalStore >/dev/null 2>&1; then fail "Multiple APFS stores."; fi
    disk=$(field "$store" ParentWholeDisk)
    [[ "$disk" =~ ^disk[0-9]+$ && $(field "$disk" Internal) == true ]] || fail "Internal disk unavailable."
    esp=$(diskutil list "$disk" | awk '$2=="EFI"{print $NF}')
    [[ "$esp" =~ ^disk[0-9]+s[0-9]+$ && $(field "$esp" ParentWholeDisk) == "$disk" && $(field "$esp" Content) == EFI ]] || fail "No unique EFI."
    diskutil mount "$esp"
    mp=$(field "$esp" MountPoint)
    [[ "$mp" == /Volumes/* && $(field "$mp" DeviceIdentifier) == "$esp" ]] || fail "Unexpected EFI mount."
    cd "$mp/EFI/OC"
    [[ -f Kexts/WhateverXe.kext/Contents/Info.plist ]] && grep -q 'Vostro 4628 V12 WM2PPC' config.plist || fail "Unrecognized Vostro EFI. No changes."
    tmp=$(mktemp -d .cleanup.XXXXXX); trap 'rm -rf "$tmp"' EXIT
    cp config.plist "$tmp/original"
    cp "$tmp/original" "$tmp/new"
    clean "$tmp/new" Vostro-HDMI-2.3/before
    if cmp -s "$tmp/original" "$tmp/new"; then echo "No matching EFI properties to remove."; exit 0; fi
    backup=$(mktemp -d Vostro-2.6-backup.XXXXXX)
    cp "$tmp/original" "$backup/config.plist"
    cmp "$backup/config.plist" config.plist
    mv "$tmp/new" config.plist
    sync
    echo "EFI updated. Backup: $PWD/$backup/config.plist"
    exit 0
fi
[[ $EUID != 0 ]] || fail "Open this command without sudo."
label=com.emirex.vostro.hdmi
target="gui/$UID/$label"
if launchctl print "$target" >/dev/null 2>&1; then launchctl bootout "$target"; fi
dest="$HOME/Library/Application Support/VostroHDMI"
rm -f "$HOME/Library/LaunchAgents/$label.plist" "$dest/vostro-hdmi" "$dest/status.txt"
rmdir "$dest" 2>/dev/null || true
echo "Previous HDMI routing and display monitor removed for this account."
sudo /bin/bash "$PWD/Remove-HDMI.command" efi
echo "Restart to apply EFI changes."
