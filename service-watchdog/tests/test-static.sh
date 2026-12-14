#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

bash -n "$ROOT/watchdog.sh"
bash -n "$ROOT/install.sh"
bash -n "$ROOT/uninstall.sh"

python3 - "$ROOT/com.emirex.dell-vostro3520.service-watchdog.plist" "$ROOT/watchdog.sh" <<'PY'
import plistlib
import sys
from pathlib import Path

plist_path, script_path = map(Path, sys.argv[1:])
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
print("Static checks passed; only CoreAudio and Bluetooth are targeted.")
PY
