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
    local key='NVRAM.Add.7C436110-AB2A-4BBB-A880-FE41995C9F82.boot-args' args
    args=$(plutil -extract "$key" raw -o - "$cfg")
    if [[ " $args " = *" -wex-edp-blank "* ]]; then
        args=$(printf '%s\n' "$args" | awk '{for(i=1;i<=NF;i++)if($i!="-wex-edp-blank"){printf "%s%s",sep,$i;sep=" "}}')
        plutil -replace "$key" -string "$args" "$cfg"
    fi
    if plutil -extract "DeviceProperties.Add.PciRoot(0x0)/Pci(0x1f,0x3)" xml1 -o - "$cfg" >/dev/null 2>&1; then
        hda='PciRoot(0x0)/Pci(0x1f,0x3)'
    fi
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
root=$(cd "$(dirname "$0")/.." && pwd -P)
verify(){ (cd "$1" && shasum -a 256 -c "$root/$2.sha256" >/dev/null); }
if [ "$action" = check ]; then
    verify "$root/drivers" updated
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
bak="$oc/Vostro-2.5"
[ -f "$cfg" ] || fail "OpenCore not found."
cd "$oc"
mkdir .vostro25-lock || fail "Another update is active or interrupted."
tmp="$oc/.vostro25-lock"
targets=(Kexts/RTL8821C-Dell.kext Kexts/RTL88WiFi.kext config.plist)
changed=0
cleanup(){
    local rc=$? t
    trap - EXIT
    if ((changed)); then
        echo "Restoring previous files..." >&2
        for t in "${targets[@]}"; do
            if [[ -e "$tmp/original/$t" ]]; then
                if [[ -e "$t" ]]; then mv "$t" "$tmp/rejected/$t" || exit 1; fi
                mv "$tmp/original/$t" "$t" || exit 1
            fi
        done
    fi
    rm -rf "$tmp"
    exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
mkdir -p "$tmp"/{new,original,rejected}/Kexts
if [[ $action == restore ]]; then
    cmp -s "$cfg" "$bak/after" && verify Kexts updated || fail "EFI changed or no matching backup."
    [[ $(shasum -a 256 "$bak/config.plist" | awk '{print $1}') == "$(cat "$bak/config.sha256")" ]] || fail "Backup config mismatch."
    verify "$bak/Kexts" stock || fail "Backup mismatch."
    for t in "${targets[@]}"; do cp -R "$bak/$t" "$tmp/new/$t"; done
    cmp "$bak/config.plist" "$tmp/new/config.plist"
    verify "$tmp/new/Kexts" stock
    expected="$bak/after"
else
    verify "$root/drivers" updated || fail "Damaged package."
    if verify Kexts updated 2>/dev/null; then
        if [[ -f "$bak/after" ]]; then
            cmp -s "$cfg" "$bak/after" || fail "Config changed since installation."
        else
            cp "$cfg" "$tmp/test.plist"
            patch_config "$tmp/test.plist"
            cmp -s "$cfg" "$tmp/test.plist" || fail "Custom EFI with updated drivers. Review manually."
        fi
        echo "Already installed."; exit 0
    fi
    verify Kexts stock || fail "Different Realtek drivers detected. No changes."
    [[ $(shasum -a 256 Kexts/WhateverXe.kext/Contents/MacOS/WhateverXe | awk '{print $1}') == 0a310c0838683b03810e04e00390efa27d0063977096becaeca1844735c6409f ]] || fail "Different WhateverXe version."
    grep -q 'Vostro 4628 V12 WM2PPC' "$cfg" || fail "Unexpected config."
    cp "$cfg" "$tmp/new/config.plist"
    patch_config "$tmp/new/config.plist"
    cp -R "$root/drivers/RTL8821C-Dell.kext" "$root/drivers/RTL88WiFi.kext" "$tmp/new/Kexts/"
    verify "$tmp/new/Kexts" updated
    if [[ ! -e "$bak" ]]; then
        mkdir -p "$tmp/save/Kexts"
        for t in "${targets[@]}"; do cp -R "$t" "$tmp/save/$t"; done
        cp "$tmp/new/config.plist" "$tmp/save/after"
        verify "$tmp/save/Kexts" stock
        cmp "$cfg" "$tmp/save/config.plist"
        shasum -a 256 "$tmp/save/config.plist" | awk '{print $1}' > "$tmp/save/config.sha256"
        mv "$tmp/save" "$bak"
    fi
    cmp "$tmp/new/config.plist" "$bak/after" || fail "Different prior installation."
    expected="$bak/config.plist"
fi
plutil -lint "$tmp/new/config.plist"
cmp "$cfg" "$expected"
changed=1
for t in "${targets[@]}"; do
    mv "$t" "$tmp/original/$t"
    mv "$tmp/new/$t" "$t"
done
if [[ $action == restore ]]; then verify Kexts stock; else verify Kexts updated; fi
sync
changed=0
echo "EFI $action complete. Backup: $bak"
