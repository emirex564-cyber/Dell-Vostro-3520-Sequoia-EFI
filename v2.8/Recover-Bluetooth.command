#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
[[ $(uname -m) == x86_64 && ( $(sw_vers -productVersion) == 15.* || $(sw_vers -productVersion) == 26.* ) ]] || exit 1
echo "This will disconnect Bluetooth accessories. Use the built-in keyboard."
if ! ioreg -p IOUSB -l -w0 | awk '/\+-o /{v=p=0} /"idVendor" = 3034$/{v=1} /"idProduct" = 51241$/{p=1} v&&p{ok=1} END{exit !ok}'; then
    echo "Realtek 0BDA:C829 not detected over USB. Restarting bluetoothd cannot recover a missing USB device."
    exit 1
fi
sudo launchctl kickstart -k system/com.apple.bluetoothd || { echo "macOS denied service recovery. No settings were changed."; exit 1; }
sleep 3
pgrep -x bluetoothd >/dev/null
echo "Bluetooth service running. Try connecting again."
