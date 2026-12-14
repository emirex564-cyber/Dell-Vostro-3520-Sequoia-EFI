#!/bin/bash
# Read-only Dell Vostro 3520 Bluetooth/USB diagnostics collector.
# Captures the last 7 days of relevant unified logs and current service/hardware state.
# Does not restart services, change NVRAM, mount/write EFI, or modify kexts.

set -u
PATH="/usr/bin:/bin:/usr/sbin:/sbin"
umask 077

if [[ "$EUID" -ne 0 ]]; then
    echo "Run with sudo so unified logs and system state can be collected:"
    echo "  sudo bash collect-bluetooth-diagnostics.sh"
    exit 1
fi

for tool in /usr/bin/log /usr/bin/python3 /usr/bin/ditto /usr/sbin/system_profiler /usr/sbin/ioreg /bin/launchctl; do
    if [[ ! -x "$tool" ]]; then
        echo "Required macOS diagnostic tool is missing: $tool" >&2
        exit 1
    fi
done

STAMP="$(/bin/date +%Y%m%d-%H%M%S)"
OUT_DIR="/Users/Shared/Dell-Vostro-3520-Bluetooth-Diagnostics-$STAMP"
ARCHIVE="/Users/Shared/Dell-Vostro-3520-Bluetooth-Diagnostics-$STAMP.zip"
/bin/mkdir -m 700 -p "$OUT_DIR"

capture() {
    local name="$1"
    shift
    echo "Collecting $name ..."
    "$@" > "$OUT_DIR/$name" 2>&1
    local status=$?
    printf "\n[command_exit_status=%s]\n" "$status" >> "$OUT_DIR/$name"
}

capture_shell() {
    local name="$1"
    local command="$2"
    echo "Collecting $name ..."
    /bin/bash -c "$command" > "$OUT_DIR/$name" 2>&1
    local status=$?
    printf "\n[command_exit_status=%s]\n" "$status" >> "$OUT_DIR/$name"
}

cat > "$OUT_DIR/README-FIRST.txt" <<'TXT'
Dell Vostro 3520 Bluetooth diagnostics
======================================

This is a READ-ONLY diagnostic bundle. It does not change the EFI, NVRAM,
kernel extensions, Bluetooth settings, or launchd services, and it does not
restart the computer or any process.

Collected:
- Up to 7 days of Bluetooth, BlueTool, Realtek, USB/XHCI and related launchd logs.
- Current bluetoothd and project-watchdog launchd state.
- Bluetooth and USB hardware reports and IORegistry snapshots.
- Loaded Bluetooth/USB-related kernel extensions.
- Recent Bluetooth/BlueTool/IOBluetooth/kernel crash reports, if present.
- Relevant Bluetooth NVRAM keys and OS/build information.

Privacy:
- Common serial-number fields, MAC addresses and /Users/<name> paths are redacted.
- Bluetooth device names may still appear in system_profiler output. Review the
  files before sharing if you do not want paired-device names disclosed.
- No OpenCore config.plist, SMBIOS serial, MLB or SystemUUID is intentionally copied.

For the most useful result, run this while Bluetooth is missing and BEFORE toggling
Bluetooth, restarting bluetoothd, sleeping/waking, or rebooting. The last-7-day
unified logs are also collected in case the failure happened earlier.
TXT

capture "date-and-os.txt" /bin/bash -c 'date; sw_vers; uname -a; uptime; sysctl -n hw.model 2>&1; sysctl kern.boottime 2>&1'
capture "bluetooth-system-profiler.txt" /usr/sbin/system_profiler SPBluetoothDataType -detailLevel full
capture "usb-system-profiler.txt" /usr/sbin/system_profiler SPUSBDataType -detailLevel full
capture "ioreg-usb-tree.txt" /usr/sbin/ioreg -p IOUSB -l -w0
capture "ioreg-bluetooth-controller.txt" /usr/sbin/ioreg -r -c IOBluetoothHostControllerUSBTransport -l -w0
capture "ioreg-bluetooth-service-matches.txt" /bin/bash -c '/usr/sbin/ioreg -p IOService -l -w0 | /usr/bin/grep -i -E -C 5 "Bluetooth|RTL8821|0BDA|C829|USBToolBox|UTBMap|XHCI|IOUSBHost"'
capture "bluetoothd-launchctl.txt" /bin/bash -c 'echo "=== launchctl print system/com.apple.bluetoothd ==="; /bin/launchctl print system/com.apple.bluetoothd; echo; echo "=== launchctl list Bluetooth ==="; /bin/launchctl list | /usr/bin/grep -i bluetooth; echo; echo "=== disabled Bluetooth jobs ==="; /bin/launchctl print-disabled system | /usr/bin/grep -i -C 2 bluetooth'
capture "project-watchdog-launchctl.txt" /bin/bash -c 'echo "=== launchctl print watchdog ==="; /bin/launchctl print system/com.emirex.dell-vostro3520.service-watchdog; echo; echo "=== watchdog log entries ==="; /usr/bin/log show --last 7d --style compact --predicate "eventMessage CONTAINS[c] \\"DellVostro3520ServiceWatchdog\\""'
capture "bluetooth-processes.txt" /bin/bash -c '/bin/ps -axo pid,ppid,stat,lstart,command | /usr/bin/grep -i -E "bluetoothd|BlueTool|bluetoothuserd|IOBluetooth|Realtek|RTL8821" | /usr/bin/grep -v grep; echo; /usr/bin/pgrep -alf "bluetooth|BlueTool|IOBluetooth"'
capture "loaded-bluetooth-usb-kexts.txt" /bin/bash -c '/usr/bin/kmutil showloaded 2>&1 | /usr/bin/grep -i -E "bluetooth|BlueTool|Realtek|RTL8821|USBToolBox|UTBMap|XHCI|IOUSB"'
capture "bluetooth-nvram.txt" /bin/bash -c 'echo "=== Bluetooth NVRAM keys ==="; /usr/sbin/nvram -p | /usr/bin/grep -i -E "^bluetooth(InternalControllerInfo|ExternalDongleFailed|HostControllerSwitchBehavior):"; echo; echo "=== boot-args ==="; /usr/sbin/nvram boot-args'
capture "system-disk-info.txt" /usr/sbin/diskutil info /

echo "Collecting 7-day Bluetooth/USB unified logs ..."
PREDICATE='(process == "bluetoothd") OR (process == "BlueTool") OR (process == "bluetoothuserd") OR (eventMessage CONTAINS[c] "Bluetooth") OR (eventMessage CONTAINS[c] "RTL8821") OR (eventMessage CONTAINS[c] "0BDA:C829") OR (eventMessage CONTAINS[c] "IOUSBHost") OR (eventMessage CONTAINS[c] "XHCI") OR (eventMessage CONTAINS[c] "USBToolBox") OR (eventMessage CONTAINS[c] "UTBMap")'
/usr/bin/log show --last 7d --style compact --info --debug --predicate "$PREDICATE" \
    > "$OUT_DIR/unified-bluetooth-usb-7days.log" 2>&1
printf "\n[command_exit_status=%s]\n" "$?" >> "$OUT_DIR/unified-bluetooth-usb-7days.log"

echo "Collecting 24-hour Bluetooth daemon and launchd logs ..."
/usr/bin/log show --last 24h --style compact --info --debug \
    --predicate '(process == "bluetoothd") OR (process == "BlueTool") OR (process == "bluetoothuserd") OR (process == "launchd" AND (eventMessage CONTAINS[c] "com.apple.bluetoothd"))' \
    > "$OUT_DIR/unified-bluetooth-launchd-24hours.log" 2>&1
printf "\n[command_exit_status=%s]\n" "$?" >> "$OUT_DIR/unified-bluetooth-launchd-24hours.log"

echo "Collecting recent related crash reports ..."
REPORT_DIR="$OUT_DIR/DiagnosticReports"
/bin/mkdir -m 700 -p "$REPORT_DIR"
for base in /Library/Logs/DiagnosticReports /Users; do
    if [[ -d "$base" ]]; then
        /usr/bin/find "$base" -type f -path '*/DiagnosticReports/*' -mtime -7 \
            \( -iname '*bluetoothd*' -o -iname '*bluetool*' -o -iname '*iobluetooth*' -o -iname '*kernel*' \) \
            -print0 2>/dev/null |
        while IFS= read -r -d '' report; do
            name="$(/usr/bin/basename "$report")"
            case "$report" in
                /Library/*) prefix="system" ;;
                *) prefix="user" ;;
            esac
            /bin/cp -p "$report" "$REPORT_DIR/$prefix-$name" 2>/dev/null || true
        done
    fi
done

echo "Redacting common identifiers from text reports ..."
/usr/bin/python3 - "$OUT_DIR" <<'PY'
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
patterns = [
    (re.compile(r'(?im)^(\s*(?:Serial Number(?: \(system\))?|IOPlatformSerialNumber|SystemSerialNumber|SystemUUID|Hardware UUID|MLB)\s*[:=]\s*).+$'), r'\1[REDACTED]'),
    (re.compile(r'(?i)(IOPlatformSerialNumber\s*=\s*)("[^"]+"|[^,\n]+)'), r'\1"[REDACTED]"'),
    (re.compile(r'(?i)(SystemUUID\s*=\s*)("[^"]+"|[^,\n]+)'), r'\1"[REDACTED]"'),
    (re.compile(r'\b(?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}\b'), '[REDACTED-MAC]'),
    (re.compile(r'/Users/[^/\s]+'), '/Users/[REDACTED]'),
]
for path in root.rglob("*"):
    if not path.is_file():
        continue
    try:
        original = path.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError):
        continue
    cleaned = original
    for pattern, replacement in patterns:
        cleaned = pattern.sub(replacement, cleaned)
    if cleaned != original:
        path.write_text(cleaned, encoding="utf-8")
PY

cat > "$OUT_DIR/COLLECTION-SUMMARY.txt" <<TXT
Collected at: $(/bin/date)
Machine model: $(/usr/sbin/sysctl -n hw.model 2>/dev/null || echo unknown)
macOS version: $(/usr/bin/sw_vers -productVersion 2>/dev/null || echo unknown)
Build: $(/usr/bin/sw_vers -buildVersion 2>/dev/null || echo unknown)
Log window: last 7 days (Bluetooth/USB/XHCI/launchd filtered), plus last 24 hours daemon-focused.
EFI modified: NO
Services restarted: NO
NVRAM modified: NO
TXT

echo "Creating compressed diagnostic archive ..."
if ! /usr/bin/ditto -c -k --sequesterRsrc --keepParent "$OUT_DIR" "$ARCHIVE"; then
    echo "Could not create ZIP archive. Diagnostic folder remains at: $OUT_DIR" >&2
    exit 1
fi
/bin/chmod 600 "$ARCHIVE"

echo
echo "DIAGNOSTICS COMPLETE"
echo "Archive: $ARCHIVE"
echo "Folder:  $OUT_DIR"
echo "No EFI files or Bluetooth services were changed."
echo "Review paired-device names in bluetooth-system-profiler.txt before sharing."
