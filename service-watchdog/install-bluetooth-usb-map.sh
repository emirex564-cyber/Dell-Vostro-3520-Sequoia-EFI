#!/bin/bash
# Standalone Dell Vostro 3520 RTL8821C Bluetooth USB-map installer.
# It finds the EFI partition on the physical disk backing the currently running macOS root.
# It never accepts a target path and aborts if the system EFI cannot be identified uniquely.
#
# Run: sudo bash install-bluetooth-usb-map.sh

set -euo pipefail

if [[ "$EUID" -ne 0 ]]; then
    echo "Administrator permission is required. Run:" >&2
    echo "  sudo bash \"$0\"" >&2
    exit 1
fi

if [[ "$#" -ne 0 ]]; then
    echo "This installer automatically selects the EFI on the current macOS system disk." >&2
    echo "Do not pass a disk or volume path." >&2
    exit 2
fi

for tool in /usr/sbin/diskutil /usr/bin/plutil /usr/bin/python3 /usr/bin/ditto /usr/sbin/system_profiler; do
    if [[ ! -x "$tool" ]]; then
        echo "Required macOS tool is missing: $tool" >&2
        exit 1
    fi
done

WORK_DIR="$(/usr/bin/mktemp -d /tmp/vostro3520-bluetooth.XXXXXX)"
BACKUP_DIR=""
EFI_ROOT=""
CONFIG=""
KEXTS=""
MAP_DEST=""
ROLLBACK_NEEDED=0

on_exit() {
    local status=$?
    trap - EXIT

    if [[ "$ROLLBACK_NEEDED" -eq 1 && -n "$BACKUP_DIR" && -d "$BACKUP_DIR/EFI" ]]; then
        echo "An error occurred. Restoring the original Bluetooth-related EFI files..." >&2
        /bin/cp -p "$BACKUP_DIR/EFI/OC/config.plist" "$CONFIG" 2>/dev/null || true
        /bin/rm -rf "$KEXTS/UTBMap.kext" "$KEXTS/UTBDefault.kext" 2>/dev/null || true
        if [[ -d "$BACKUP_DIR/EFI/OC/Kexts/UTBMap.kext" ]]; then
            /usr/bin/ditto "$BACKUP_DIR/EFI/OC/Kexts/UTBMap.kext" "$KEXTS/UTBMap.kext" 2>/dev/null || true
        fi
        if [[ -d "$BACKUP_DIR/EFI/OC/Kexts/UTBDefault.kext" ]]; then
            /usr/bin/ditto "$BACKUP_DIR/EFI/OC/Kexts/UTBDefault.kext" "$KEXTS/UTBDefault.kext" 2>/dev/null || true
        fi
        echo "Rollback attempted. The full original EFI backup is preserved at: $BACKUP_DIR/EFI" >&2
    fi

    /bin/rm -rf "$WORK_DIR"
    exit "$status"
}
trap on_exit EXIT

echo "[1/6] Detecting the physical disk that contains the running macOS system..."
DETECTED="$(/usr/bin/python3 - <<'PY'
import plistlib
import re
import subprocess
import sys

DISKUTIL = "/usr/sbin/diskutil"

def plist_command(args):
    result = subprocess.run([DISKUTIL] + args, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return plistlib.loads(result.stdout)

def walk(value):
    if isinstance(value, dict):
        yield value
        for child in value.values():
            yield from walk(child)
    elif isinstance(value, list):
        for child in value:
            yield from walk(child)

try:
    root = plist_command(["info", "-plist", "/"])
    container_ref = root.get("APFSContainerReference")
    physical_stores = []

    if container_ref:
        apfs = plist_command(["apfs", "list", "-plist"])
        matches = [
            item for item in walk(apfs)
            if item.get("ContainerReference") == container_ref
        ]
        if len(matches) != 1:
            raise RuntimeError(
                f"Could not uniquely identify the APFS container {container_ref}."
            )
        stores = matches[0].get("PhysicalStores") or matches[0].get("APFSPhysicalStores") or []
        for item in stores:
            if isinstance(item, dict):
                device = item.get("DeviceIdentifier")
            else:
                device = item
            if device:
                physical_stores.append(device)
    else:
        root_device = root.get("DeviceIdentifier", "")
        whole = root.get("PartOfWhole") or root.get("ParentWholeDisk")
        if not whole:
            match = re.match(r"^(disk\d+)s\d+", root_device)
            whole = match.group(1) if match else None
        if whole:
            physical_stores.append(root_device if root_device else whole)

    if not physical_stores:
        raise RuntimeError("No physical store for the running macOS system was found.")

    whole_disks = set()
    for store in physical_stores:
        info = plist_command(["info", "-plist", store])
        whole = info.get("PartOfWhole") or info.get("ParentWholeDisk")
        if not whole:
            match = re.match(r"^(disk\d+)s\d+$", store)
            whole = match.group(1) if match else None
        if not whole:
            raise RuntimeError(f"Could not resolve the physical disk for {store}.")
        whole_disks.add(whole)

    listing = plist_command(["list", "-plist"])
    all_disks = listing.get("AllDisksAndPartitions", [])
    if not all_disks:
        raise RuntimeError("diskutil did not return the physical partition map.")

    efi_type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
    candidates = []
    for whole in sorted(whole_disks):
        parents = [item for item in all_disks if item.get("DeviceIdentifier") == whole]
        if len(parents) != 1:
            raise RuntimeError(f"Could not uniquely inspect physical disk {whole}.")
        for partition in parents[0].get("Partitions", []):
            content = str(partition.get("Content", "")).strip().lower()
            part_type = str(
                partition.get("PartitionType")
                or partition.get("PartitionMapPartitionType")
                or ""
            ).strip().lower()
            if content == "efi" or part_type == efi_type:
                identifier = partition.get("DeviceIdentifier")
                if identifier:
                    candidates.append((whole, identifier))

    unique = sorted(set(candidates))
    if len(unique) != 1:
        found = ", ".join(f"{disk}/{part}" for disk, part in unique) or "none"
        raise RuntimeError(
            "The system disk did not resolve to exactly one EFI partition "
            f"(found: {found}). No disk will be modified."
        )

    print(unique[0][0] + "\t" + unique[0][1])
except Exception as exc:
    print("EFI auto-detection failed: " + str(exc), file=sys.stderr)
    sys.exit(1)
PY
)"

IFS=$'\t' read -r SYSTEM_DISK EFI_PARTITION <<< "$DETECTED"
if [[ -z "$SYSTEM_DISK" || -z "$EFI_PARTITION" ]]; then
    echo "Could not determine the system EFI partition. No changes were made." >&2
    exit 1
fi

echo "System physical disk: $SYSTEM_DISK"
echo "System EFI partition: $EFI_PARTITION"

EFI_INFO="$(/usr/sbin/diskutil info -plist "$EFI_PARTITION")"
MOUNT_POINT="$(printf '%s' "$EFI_INFO" | /usr/bin/python3 -c 'import plistlib,sys; print(plistlib.loads(sys.stdin.buffer.read()).get("MountPoint") or "")')"

if [[ -z "$MOUNT_POINT" ]]; then
    echo "[2/6] Mounting the detected system EFI partition..."
    /usr/sbin/diskutil mount "$EFI_PARTITION" >/dev/null
    EFI_INFO="$(/usr/sbin/diskutil info -plist "$EFI_PARTITION")"
    MOUNT_POINT="$(printf '%s' "$EFI_INFO" | /usr/bin/python3 -c 'import plistlib,sys; print(plistlib.loads(sys.stdin.buffer.read()).get("MountPoint") or "")')"
fi

if [[ -z "$MOUNT_POINT" || ! -d "$MOUNT_POINT" ]]; then
    echo "The detected EFI partition could not be mounted. No changes were made." >&2
    exit 1
fi

EFI_ROOT="$MOUNT_POINT/EFI"
CONFIG="$EFI_ROOT/OC/config.plist"
KEXTS="$EFI_ROOT/OC/Kexts"
MAP_DEST="$KEXTS/UTBMap.kext"

if [[ ! -f "$CONFIG" || ! -d "$KEXTS" ]]; then
    echo "The system EFI ($EFI_PARTITION) does not contain EFI/OC/config.plist and Kexts/." >&2
    echo "No other disk or mounted EFI will be searched or modified." >&2
    exit 1
fi

/usr/bin/plutil -lint "$CONFIG" >/dev/null

for bundle in USBToolBox.kext RTL8821C-Dell.kext BlueToolFixup.kext; do
    if [[ ! -d "$KEXTS/$bundle" ]]; then
        echo "Expected Vostro 3520 kext is missing: $bundle" >&2
        echo "This does not look like the expected Dell Vostro 3520 EFI. No changes were made." >&2
        exit 1
    fi
done

echo "[3/6] Confirming the Realtek RTL8821C Bluetooth hardware..."
USB_REPORT="$(/usr/sbin/system_profiler SPUSBDataType -detailLevel mini 2>/dev/null || true)"
if ! printf '%s' "$USB_REPORT" | /usr/bin/grep -qi '0x0bda' ||
   ! printf '%s' "$USB_REPORT" | /usr/bin/grep -qi '0xc829'; then
    echo "Realtek Bluetooth USB device 0BDA:C829 was not found." >&2
    echo "This installer is for Dell Vostro 3520 with RTL8821C only. No changes were made." >&2
    exit 1
fi

echo "Detected Realtek RTL8821C (USB 0BDA:C829)."
echo "[4/6] Creating and verifying a complete EFI backup..."

STAMP="$(/bin/date +%Y%m%d-%H%M%S)"
BACKUP_DIR="/Users/Shared/Dell-Vostro-3520-EFI-Backup-$STAMP"
if [[ -e "$BACKUP_DIR" ]]; then
    echo "Backup destination already exists: $BACKUP_DIR" >&2
    exit 1
fi
/bin/mkdir -p "$BACKUP_DIR"

if ! /usr/bin/ditto "$EFI_ROOT" "$BACKUP_DIR/EFI"; then
    echo "Full EFI backup failed. The original EFI has not been changed." >&2
    /bin/rm -rf "$BACKUP_DIR"
    exit 1
fi

if [[ ! -f "$BACKUP_DIR/EFI/OC/config.plist" ]] ||
   ! /usr/bin/cmp -s "$CONFIG" "$BACKUP_DIR/EFI/OC/config.plist" ||
   ! /usr/bin/diff -qr "$EFI_ROOT" "$BACKUP_DIR/EFI" >/dev/null; then
    echo "Full EFI backup verification failed. The original EFI has not been changed." >&2
    /bin/rm -rf "$BACKUP_DIR"
    exit 1
fi
echo "Verified full EFI backup: $BACKUP_DIR/EFI"

echo "[5/6] Preparing the standalone USB map..."
/bin/mkdir -p "$WORK_DIR/UTBMap.kext/Contents"
cat > "$WORK_DIR/UTBMap.kext/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>English</string>
    <key>CFBundleGetInfoString</key>
    <string>UTBMap for Dell Vostro 3520 RTL8821C Bluetooth</string>
    <key>CFBundleIdentifier</key>
    <string>com.dhinakg.UTBMap</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>UTBMap</string>
    <key>CFBundlePackageType</key>
    <string>KEXT</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1</string>
    <key>CFBundleSignature</key>
    <string>????</string>
    <key>CFBundleVersion</key>
    <string>1.1</string>
    <key>IOKitPersonalities</key>
    <dict>
        <key>XHCI</key>
        <dict>
            <key>CFBundleIdentifier</key>
            <string>com.dhinakg.USBToolBox.kext</string>
            <key>IOClass</key>
            <string>USBToolBox</string>
            <key>IOMatchCategory</key>
            <string>USBToolBox</string>
            <key>IOPCIPrimaryMatch</key>
            <string>0x51ed8086</string>
            <key>IOProviderClass</key>
            <string>IOPCIDevice</string>
            <key>IOProviderMergeProperties</key>
            <dict>
                <key>port-count</key>
                <data>DgAAAA==</data>
                <key>ports</key>
                <dict>
                    <key>HS01</key>
                    <dict>
                        <key>#comment</key>
                        <string>USB 3 Type-A port 1, USB 2 companion</string>
                        <key>UsbConnector</key>
                        <integer>3</integer>
                        <key>port</key>
                        <data>AQAAAA==</data>
                    </dict>
                    <key>HS02</key>
                    <dict>
                        <key>#comment</key>
                        <string>USB 3 Type-A port 2, USB 2 companion</string>
                        <key>UsbConnector</key>
                        <integer>3</integer>
                        <key>port</key>
                        <data>AgAAAA==</data>
                    </dict>
                    <key>HS03</key>
                    <dict>
                        <key>#comment</key>
                        <string>USB 2.0 Type-A port</string>
                        <key>UsbConnector</key>
                        <integer>0</integer>
                        <key>port</key>
                        <data>AwAAAA==</data>
                    </dict>
                    <key>HS05</key>
                    <dict>
                        <key>#comment</key>
                        <string>Internal fingerprint reader port</string>
                        <key>UsbConnector</key>
                        <integer>255</integer>
                        <key>port</key>
                        <data>BQAAAA==</data>
                    </dict>
                    <key>HS06</key>
                    <dict>
                        <key>#comment</key>
                        <string>Internal webcam port</string>
                        <key>UsbConnector</key>
                        <integer>255</integer>
                        <key>port</key>
                        <data>BgAAAA==</data>
                    </dict>
                    <key>HS10</key>
                    <dict>
                        <key>#comment</key>
                        <string>Internal Realtek RTL8821C Bluetooth USB 0BDA:C829</string>
                        <key>UsbConnector</key>
                        <integer>255</integer>
                        <key>port</key>
                        <data>CgAAAA==</data>
                    </dict>
                    <key>SS01</key>
                    <dict>
                        <key>#comment</key>
                        <string>USB 3 Type-A port 1, SuperSpeed companion</string>
                        <key>UsbConnector</key>
                        <integer>3</integer>
                        <key>port</key>
                        <data>DQAAAA==</data>
                    </dict>
                    <key>SS02</key>
                    <dict>
                        <key>#comment</key>
                        <string>USB 3 Type-A port 2, SuperSpeed companion</string>
                        <key>UsbConnector</key>
                        <integer>3</integer>
                        <key>port</key>
                        <data>DgAAAA==</data>
                    </dict>
                </dict>
            </dict>
        </dict>
    </dict>
    <key>OSBundleLibraries</key>
    <dict>
        <key>com.dhinakg.USBToolBox.kext</key>
        <string>1.0.0</string>
    </dict>
    <key>OSBundleRequired</key>
    <string>Root</string>
</dict>
</plist>
PLIST

/usr/bin/plutil -lint "$WORK_DIR/UTBMap.kext/Contents/Info.plist" >/dev/null

echo "[6/6] Updating only the detected system EFI..."
ROLLBACK_NEEDED=1
/bin/rm -rf "$MAP_DEST"
/usr/bin/ditto "$WORK_DIR/UTBMap.kext" "$MAP_DEST"

if ! /usr/bin/python3 - "$CONFIG" <<'PY'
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

usb_entry = next(
    (entry for entry in kernel_add if entry.get("BundlePath") == "USBToolBox.kext" and entry.get("Enabled") is True),
    None,
)
if usb_entry is None:
    raise SystemExit("USBToolBox.kext is not enabled in Kernel -> Add.")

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
    i for i, entry in enumerate(kernel_add)
    if entry.get("BundlePath") == "USBToolBox.kext"
)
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
    echo "OpenCore config.plist update failed." >&2
    exit 1
fi

/usr/bin/plutil -lint "$CONFIG" >/dev/null
/usr/bin/plutil -lint "$MAP_DEST/Contents/Info.plist" >/dev/null

# UTBDefault is no longer referenced in config.plist; the original is in the verified backup.
if [[ -d "$KEXTS/UTBDefault.kext" ]]; then
    /bin/rm -rf "$KEXTS/UTBDefault.kext"
fi

ROLLBACK_NEEDED=0

echo
echo "SUCCESS: Bluetooth USB map installed on the system EFI."
echo "System disk: $SYSTEM_DISK"
echo "EFI partition: $EFI_PARTITION"
echo "Mounted EFI: $MOUNT_POINT"
echo "Backup (complete original EFI): $BACKUP_DIR/EFI"
echo "Restart macOS to load the updated OpenCore configuration."
