#!/bin/bash
# Apply the targeted Dell Vostro 3520 RTL8821C USB-map/NVRAM repair to a mounted EFI.
# Run from the repository checkout: sudo ./service-watchdog/install-bluetooth-usb-map.sh /Volumes/GBOS

set -euo pipefail

if [[ "$EUID" -ne 0 ]]; then
    echo "Run with sudo: sudo $0 /Volumes/GBOS" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd -P)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
EFI_VOLUME="/Volumes/GBOS"
if [[ "$#" -ge 1 ]]; then
    EFI_VOLUME="$1"
fi
EFI_OC="$EFI_VOLUME/EFI/OC"
KEXTS="$EFI_OC/Kexts"
CONFIG="$EFI_OC/config.plist"
MAP_SOURCE="$REPO_ROOT/EFI/OC/Kexts/UTBMap.kext"
MAP_DEST="$KEXTS/UTBMap.kext"

if [[ ! -f "$CONFIG" || ! -d "$KEXTS" ]]; then
    echo "EFI not found. Expected: $EFI_OC/config.plist and $KEXTS" >&2
    exit 1
fi
if [[ ! -f "$MAP_SOURCE/Contents/Info.plist" ]]; then
    echo "Repository UTBMap is missing: $MAP_SOURCE/Contents/Info.plist" >&2
    exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to edit config.plist safely." >&2
    exit 1
fi

/usr/bin/plutil -lint "$CONFIG" >/dev/null
/usr/bin/plutil -lint "$MAP_SOURCE/Contents/Info.plist" >/dev/null

# Only accept a mounted volume path; never guess which EFI partition is the laptop's.
case "$EFI_VOLUME" in
    /Volumes/*) ;;
    *)
        echo "EFI target must be a mounted volume under /Volumes. Got: $EFI_VOLUME" >&2
        exit 1
        ;;
esac
if [[ ! -d "$EFI_VOLUME" ]]; then
    echo "EFI volume is not mounted: $EFI_VOLUME" >&2
    echo "Mounted volumes:" >&2
    /bin/ls -1 /Volumes >&2
    exit 1
fi
EFI_VOLUME="$(cd "$EFI_VOLUME" && pwd -P)"

STAMP="$(/bin/date +%Y%m%d-%H%M%S)"
# Keep the full backup beside EFI, not inside EFI, to avoid recursive copying.
BACKUP_DIR="$EFI_VOLUME/EFI-BACKUP-$STAMP"
if [[ -e "$BACKUP_DIR" ]]; then
    echo "Backup destination already exists: $BACKUP_DIR" >&2
    exit 1
fi
/bin/mkdir -p "$BACKUP_DIR"
if ! /usr/bin/ditto "$EFI_VOLUME/EFI" "$BACKUP_DIR/EFI"; then
    echo "Full EFI backup failed. No EFI files were changed." >&2
    /bin/rm -rf "$BACKUP_DIR"
    exit 1
fi
if [[ ! -f "$BACKUP_DIR/EFI/OC/config.plist" ]] ||
   ! /usr/bin/cmp -s "$CONFIG" "$BACKUP_DIR/EFI/OC/config.plist" ||
   ! /usr/bin/diff -qr "$EFI_VOLUME/EFI" "$BACKUP_DIR/EFI" >/dev/null; then
    echo "Full EFI backup verification failed. No EFI files were changed." >&2
    /bin/rm -rf "$BACKUP_DIR"
    exit 1
fi
echo "Full EFI backup verified: $BACKUP_DIR/EFI"

rollback() {
    /bin/cp -p "$BACKUP_DIR/EFI/OC/config.plist" "$CONFIG"
    /bin/rm -rf "$MAP_DEST"
    if [[ -d "$BACKUP_DIR/EFI/OC/Kexts/UTBMap.kext" ]]; then
        /usr/bin/ditto "$BACKUP_DIR/EFI/OC/Kexts/UTBMap.kext" "$MAP_DEST"
    fi
    if [[ -d "$BACKUP_DIR/EFI/OC/Kexts/UTBDefault.kext" &&
          ! -d "$KEXTS/UTBDefault.kext" ]]; then
        /usr/bin/ditto "$BACKUP_DIR/EFI/OC/Kexts/UTBDefault.kext" "$KEXTS/UTBDefault.kext"
    fi
    echo "EFI changes rolled back. Full backup preserved: $BACKUP_DIR/EFI" >&2
}

/usr/bin/ditto "$MAP_SOURCE" "$MAP_DEST"

if ! python3 - "$CONFIG" <<'PY'
import os
import plistlib
import stat
import sys
import tempfile
from pathlib import Path

config_path = Path(sys.argv[1])
with config_path.open("rb") as f:
    config = plistlib.load(f)

kernel_add = config.get("Kernel", {}).get("Add", [])
required = ("USBToolBox.kext", "RTL8821C-Dell.kext", "BlueToolFixup.kext")
for bundle in required:
    matches = [entry for entry in kernel_add if entry.get("BundlePath") == bundle]
    if not matches or not any(entry.get("Enabled") is True for entry in matches):
        raise SystemExit(f"Required enabled Kernel/Add entry not found: {bundle}")

map_entry = {
    "Arch": "Any",
    "BundlePath": "UTBMap.kext",
    "Comment": "Vostro 3520 USB map: HS10 internal RTL8821C Bluetooth (0BDA:C829)",
    "Enabled": True,
    "ExecutablePath": "",
    "MaxKernel": "",
    "MinKernel": "",
    "PlistPath": "Contents/Info.plist",
}
kernel_add = [
    entry for entry in kernel_add
    if entry.get("BundlePath") not in ("UTBDefault.kext", "UTBMap.kext")
]
usb_index = next(
    (i for i, entry in enumerate(kernel_add)
     if entry.get("BundlePath") == "USBToolBox.kext"),
    None,
)
if usb_index is None:
    raise SystemExit("USBToolBox.kext entry is missing.")
kernel_add.insert(usb_index + 1, map_entry)
config["Kernel"]["Add"] = kernel_add

guid = "7C436110-AB2A-4BBB-A880-FE41995C9F82"
nvram = config.setdefault("NVRAM", {})
nv_add = nvram.setdefault("Add", {}).setdefault(guid, {})
nv_add["bluetoothInternalControllerInfo"] = bytes(14)
nv_add["bluetoothExternalDongleFailed"] = bytes(1)
nv_add["bluetoothHostControllerSwitchBehavior"] = "always"

boot_args = nv_add.get("boot-args", "")
if not isinstance(boot_args, str):
    raise SystemExit("NVRAM boot-args is not a string; refusing to rewrite it.")
args = boot_args.split()
if "-btlfxboardid" not in args:
    args.append("-btlfxboardid")
nv_add["boot-args"] = " ".join(args)

nv_delete = nvram.setdefault("Delete", {}).setdefault(guid, [])
for key in (
    "bluetoothInternalControllerInfo",
    "bluetoothExternalDongleFailed",
    "bluetoothHostControllerSwitchBehavior",
):
    if key not in nv_delete:
        nv_delete.append(key)

mode = stat.S_IMODE(config_path.stat().st_mode)
fd, temp_name = tempfile.mkstemp(prefix="config.plist.", suffix=".tmp", dir=str(config_path.parent))
try:
    with os.fdopen(fd, "wb") as f:
        plistlib.dump(config, f, fmt=plistlib.FMT_XML, sort_keys=False)
    os.chmod(temp_name, mode)
    os.replace(temp_name, config_path)
finally:
    if os.path.exists(temp_name):
        os.unlink(temp_name)
PY
then
    rollback
    exit 1
fi

if ! /usr/bin/plutil -lint "$CONFIG" || ! /usr/bin/plutil -lint "$MAP_DEST/Contents/Info.plist"; then
    rollback
    exit 1
fi

# UTBDefault is no longer referenced by config.plist. Keep its backup outside Kexts.
if [[ -d "$KEXTS/UTBDefault.kext" ]]; then
    /bin/rm -rf "$KEXTS/UTBDefault.kext"
fi

echo "Bluetooth USB map installed."
echo "Controller: Intel XHCI 8086:51ED"
echo "Bluetooth port: HS10, Internal (UsbConnector=255), Realtek 0BDA:C829"
echo "NVRAM: 14-byte internal controller info, 1-byte external-dongle flag, switch behavior=always"
echo "Backup: $BACKUP_DIR"
echo "Restart macOS to apply the OpenCore changes."
