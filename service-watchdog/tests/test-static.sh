#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

bash -n "$ROOT/watchdog.sh"
bash -n "$ROOT/install.sh"
bash -n "$ROOT/uninstall.sh"
bash -n "$ROOT/install-bluetooth-usb-map.sh"
bash -n "$ROOT/collect-bluetooth-diagnostics.sh"


python3 - "$ROOT/install-bluetooth-usb-map.sh" <<'PY'
import sys
from pathlib import Path

script = Path(sys.argv[1]).read_text(encoding="utf-8")
diagnostic = (Path(sys.argv[1]).parent / "collect-bluetooth-diagnostics.sh").read_text(encoding="utf-8")
assert "log show --last 7d" in diagnostic
assert "SPBluetoothDataType" in diagnostic
assert "IOUSB" in diagnostic
assert "launchctl print system/com.apple.bluetoothd" in diagnostic
assert "DIAGNOSTICS COMPLETE" in diagnostic
for forbidden in ("launchctl kickstart", "launchctl bootout", "diskutil mount", "killall", "pkill"):
    assert forbidden not in diagnostic, f"Diagnostic collector must be read-only: {forbidden}"

checks = [
    'plist_command(["apfs", "list", "-plist"])',
    'plist_command(["list", "-plist"])',
    'BACKUP_DIR="/Users/Shared/Dell-Vostro-3520-EFI-Backup-$STAMP"',
    'system_profiler SPUSBDataType',
    'for tool in /usr/sbin/diskutil /usr/bin/plutil /usr/bin/python3 /usr/bin/ditto /usr/sbin/system_profiler; do',
    '0x0bda',
    '0xc829',
    'sudo bash install-bluetooth-usb-map.sh',
    'No other disk or mounted EFI will be searched or modified.',
]
for check in checks:
    assert check in script, f"Missing standalone auto-detection safeguard: {check}"
assert '/usr/bin/system_profiler' not in script, "system_profiler must use its macOS path under /usr/sbin."
assert '/Volumes/GBOS' not in script, "Installer must not hard-code the old external EFI mount."
assert 'MAP_SOURCE=' not in script, "Installer must not depend on a repository checkout."
assert 'The system disk did not resolve to exactly one EFI partition' in script
print("Standalone EFI auto-detection and backup checks passed.")
PY


python3 - "$ROOT/com.emirex.dell-vostro3520.service-watchdog.plist" "$ROOT/watchdog.sh" "$ROOT/../EFI/OC/config.plist" "$ROOT/../EFI/OC/Kexts/UTBMap.kext/Contents/Info.plist" "$ROOT/../files.json" "$ROOT/../prepare-efi.py" <<'PY'
import hashlib
import json
import plistlib
import sys
from pathlib import Path

plist_path, script_path, config_path, map_path, manifest_path, prepare_path = map(Path, sys.argv[1:])
with plist_path.open("rb") as f:
    data = plistlib.load(f)
assert data["Label"] == "com.emirex.dell-vostro3520.service-watchdog"
assert data["StartInterval"] == 30
assert data["RunAtLoad"] is True
assert data["ProgramArguments"] == [
    "/usr/local/libexec/dell-vostro3520-service-watchdog/watchdog.sh"
]

script = script_path.read_text(encoding="utf-8")
expected = {
    '"com.apple.audio.coreaudiod"',
    '"com.apple.bluetoothd"',
    '"coreaudiod"',
    '"bluetoothd"',
}
for item in expected:
    assert item in script, f"Missing monitored target: {item}"
assert "killall" not in script
assert "reboot" not in script

with config_path.open("rb") as f:
    config = plistlib.load(f)
entries = config["Kernel"]["Add"]
bundles = [entry["BundlePath"] for entry in entries if entry.get("Enabled") is True]
assert "USBToolBox.kext" in bundles
assert "UTBMap.kext" in bundles
assert "UTBDefault.kext" not in bundles
assert "RTL8821C-Dell.kext" in bundles
assert "BlueToolFixup.kext" in bundles

guid = "7C436110-AB2A-4BBB-A880-FE41995C9F82"
nvram = config["NVRAM"]["Add"][guid]
assert len(nvram["bluetoothInternalControllerInfo"]) == 14
assert len(nvram["bluetoothExternalDongleFailed"]) == 1
assert nvram["bluetoothHostControllerSwitchBehavior"] == "always"
assert "-btlfxboardid" in nvram["boot-args"].split()

with map_path.open("rb") as f:
    usb_map = plistlib.load(f)
personality = usb_map["IOKitPersonalities"]["XHCI"]
assert personality["IOPCIPrimaryMatch"] == "0x51ed8086"
ports = personality["IOProviderMergeProperties"]["ports"]
assert ports["HS10"]["UsbConnector"] == 255
assert ports["HS10"]["port"] == (10).to_bytes(4, "little")

manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
map_key = "OC/Kexts/UTBMap.kext/Contents/Info.plist"
assert manifest[map_key] == hashlib.sha256(map_path.read_bytes()).hexdigest()
assert "OC/Kexts/UTBDefault.kext/Contents/Info.plist" not in manifest
assert map_key in prepare_path.read_text(encoding="utf-8")

print("Static checks passed: watchdog targets only CoreAudio/Bluetooth; RTL8821C USB map and NVRAM are valid.")
PY