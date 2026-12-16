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
root=$(pwd -P)
action=${1:-install}
patch(){
    local cfg="$1" i n key name args total=0 found=0 part count
    clean "$cfg" "$2"
    n=$(plutil -extract Kernel.Add raw -o - "$cfg")
    for ((i=0;i<n;i++)); do
        name=$(plutil -extract "Kernel.Add.$i.BundlePath" raw -o - "$cfg")
        case "$name" in
            CS8409HDA.kext|RTL88WiFi.kext|WhateverXe.kext)
                [[ $(plutil -extract "Kernel.Add.$i.Enabled" raw -o - "$cfg") == true ]] || fail "Disabled driver: $name"
                plutil -replace "Kernel.Add.$i.MaxKernel" -string 25.99.99 "$cfg"
                total=$((total+1));;
        esac
    done
    [[ $total == 3 ]] || fail "Missing required Dell drivers."
    n=$(plutil -extract Kernel.Patch raw -o - "$cfg")
    for ((i=n-1;i>=0;i--)); do
        if [[ $(plutil -extract "Kernel.Patch.$i.Identifier" raw -o - "$cfg") == org.b00t0x.WhateverXe ]]; then
            case "$(plutil -extract "Kernel.Patch.$i.Comment" raw -o - "$cfg")" in
                'Vostro 4628 V12 WM2PPC '[1-5]|'Vostro V12 CursorMode WM latch '[1-3]) plutil -remove "Kernel.Patch.$i" "$cfg";;
                *) fail "Unknown WhateverXe patch. Preserving original EFI.";;
            esac
        fi
    done
    n=$(plutil -extract Kernel.Patch raw -o - "$root/Profile.plist")
    for ((i=0;i<n;i++)); do
        if [[ $(plutil -extract "Kernel.Patch.$i.Identifier" raw -o - "$root/Profile.plist") == org.b00t0x.WhateverXe ]]; then
            part=$(plutil -extract "Kernel.Patch.$i" xml1 -o - "$root/Profile.plist")
            count=$(plutil -extract Kernel.Patch raw -o - "$cfg")
            plutil -insert "Kernel.Patch.$count" -xml "$part" "$cfg"
            found=$((found+1))
        fi
    done
    [[ $found == 8 ]] || fail "Missing V12 patches"
    key=NVRAM.Add.7C436110-AB2A-4BBB-A880-FE41995C9F82.boot-args
    args=$(plutil -extract "$key" raw -o - "$cfg")
    for name in -allow3d -disablegfxfirmware -igfxdvmt -wex-edp-keep -wex-edp-blank -wex-dell-wm2ppc; do
        if [[ " $args " != *" $name "* ]]; then args="$args $name"; fi
    done
    plutil -replace "$key" -string "$args" "$cfg"
    plutil -lint "$cfg"
}
if [[ "$action" == check ]]; then
    [[ ! -e "$3" ]] || fail "Output exists"
    cp "$2" "$3"; patch "$3" /dev/null; exit 0
fi
[[ "$action" == install || "$action" == restore ]] || fail "Use install or restore."
[[ $EUID == 0 && $(uname -m) == x86_64 ]] || fail "Administrator access on Intel required."
case $(sw_vers -productVersion) in 15.*|26.*) ;; *) fail "Intel Sequoia or Tahoe required.";; esac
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
bak=Vostro-2.8
tmp=$(mktemp -d .Vostro28.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
cp config.plist "$tmp/before"
if [[ $action == restore ]]; then
    cmp -s config.plist "$bak/after" || fail "EFI changed or matching backup missing."
    (cd "$bak" && shasum -a 256 -c checksums)
    cp "$bak/before" "$tmp/next"
else
    [[ $(shasum -a 256 Kexts/WhateverXe.kext/Contents/MacOS/WhateverXe | awk '{print $1}') == 0a310c0838683b03810e04e00390efa27d0063977096becaeca1844735c6409f ]] || fail "Matching WhateverXe V12-Dell required. Do not use 0.9.0."
    [[ -s Kexts/CS8409HDA.kext/Contents/MacOS/CS8409HDA && -s Kexts/RTL88WiFi.kext/Contents/MacOS/RTL88WiFi ]] || fail "Missing audio or Wi-Fi driver."
    if [[ -f "$bak/after" ]] && cmp -s config.plist "$bak/after"; then echo "Already installed"; exit 0; fi
    cp "$tmp/before" "$tmp/next"
    patch "$tmp/next" Vostro-HDMI-2.3/before
    if [[ ! -e "$bak" ]]; then
        mkdir "$tmp/backup"
        cp "$tmp/before" "$tmp/backup/before"
        cp "$tmp/next" "$tmp/backup/after"
        (cd "$tmp/backup" && shasum -a 256 before after > checksums)
        mv "$tmp/backup" "$bak"
    fi
    cmp "$tmp/before" "$bak/before"
    cmp "$tmp/next" "$bak/after"
fi
plutil -lint "$tmp/next"
cmp config.plist "$tmp/before"
mv -f "$tmp/next" config.plist
sync
echo "EFI $action complete. Backup: $PWD/$bak"
