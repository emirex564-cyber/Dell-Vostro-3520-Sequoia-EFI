#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
fail(){ echo "EFI: $*" >&2; exit 1; }
action=${1:-install}
field(){ diskutil info -plist "$1" | plutil -extract "$2" raw -o - -; }
gpu='PciRoot(0x0)/Pci(0x2,0x0)'
hda='PciRoot(0x0)/Pci(0x1F,0x3)'
patch_config(){
    local cfg="$1" path prefix
    plutil -lint "$cfg" >/dev/null
    for path in "$gpu" "$hda"; do
        prefix="DeviceProperties.Add.$path"
        if ! plutil -extract "$prefix" xml1 -o - "$cfg" >/dev/null 2>&1; then
            plutil -insert "$prefix" -xml '<dict/>' "$cfg"
        fi
        if plutil -extract "$prefix.hda-gfx" raw -o - "$cfg" >/dev/null 2>&1; then
            case "$(plutil -extract "$prefix.hda-gfx" raw -o - "$cfg")" in
                onboard-1|b25ib2FyZC0xAA==|b25ib2FyZC0x) ;;
                *) fail "Conflicting hda-gfx value." ;;
            esac
        else
            plutil -insert "$prefix.hda-gfx" -data b25ib2FyZC0xAA== "$cfg"
        fi
    done
    plutil -lint "$cfg"
}
if [ "$action" = check ]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    cp "$2" "$tmp/config.plist"
    patch_config "$tmp/config.plist"
    patch_config "$tmp/config.plist"
    exit 0
fi
[[ "$action" = install || "$action" = restore ]] || fail "Expected install or restore."
[[ "$EUID" = 0 && "$(uname -m)" = x86_64 && "$(sw_vers -productVersion)" = 15.* ]] || fail "Intel Sequoia and administrator privileges required."
store=$(field / APFSPhysicalStores.0.APFSPhysicalStore)
if field / APFSPhysicalStores.1.APFSPhysicalStore >/dev/null 2>&1; then fail "Multiple APFS stores."; fi
disk=$(field "$store" ParentWholeDisk)
[[ "$disk" =~ ^disk[0-9]+$ && "$(field "$disk" Internal)" = true ]] || fail "Internal disk not found."
esp=$(diskutil list "$disk" | awk '$2=="EFI" {print $NF}')
[[ "$esp" =~ ^disk[0-9]+s[0-9]+$ && "$(field "$esp" ParentWholeDisk)" = "$disk" && "$(field "$esp" Content)" = EFI ]] || fail "Cannot identify a unique EFI partition."
diskutil mount "$esp"
mp=$(field "$esp" MountPoint)
[[ "$mp" = /Volumes/* && "$(field "$mp" DeviceIdentifier)" = "$esp" ]] || fail "Mount verification failed."
oc="$mp/EFI/OC"
cfg="$oc/config.plist"
bak="$oc/Vostro-HDMI-2.3"
[ -f "$cfg" ] || fail "OpenCore not found."
tmp=$(mktemp -d "$oc/.tv.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
cp "$cfg" "$tmp/current"
if [ "$action" = restore ]; then
    cmp -s "$cfg" "$bak/after" || fail "EFI changed. Restore cancelled."
    cp "$bak/before" "$tmp/new"
else
    if [ -e "$bak" ]; then
        if cmp -s "$cfg" "$bak/after"; then echo "EFI already current."; exit 0; fi
        cmp -s "$cfg" "$bak/before" || fail "EFI has changed. Check your backup first."
    fi
    [ -f "$oc/Kexts/CS8409HDA.kext/Contents/Info.plist" ] || fail "CS8409HDA missing."
    grep -q 'Vostro 4628 V12 WM2PPC' "$cfg" || fail "Unexpected Vostro configuration."
    cp "$cfg" "$tmp/new"
    patch_config "$tmp/new"
    if [ ! -e "$bak" ]; then
        mkdir "$tmp/save"
        cp "$cfg" "$tmp/save/before"
        cp "$tmp/new" "$tmp/save/after"
        cmp "$tmp/save/before" "$tmp/current"
        cmp "$tmp/save/after" "$tmp/new"
        mv "$tmp/save" "$bak"
    fi
fi
plutil -lint "$tmp/new"
cmp "$cfg" "$tmp/current" || fail "Concurrent EFI change detected."
mv -f "$tmp/new" "$cfg"
sync
echo "Internal EFI updated. Backup: $bak"
