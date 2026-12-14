#!/bin/bash
# Remove only this project's watchdog. Apple audio/Bluetooth services are untouched.

set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "Run this uninstaller with sudo: sudo $0" >&2
    exit 1
fi

LABEL="com.emirex.dell-vostro3520.service-watchdog"
PLIST_DEST="/Library/LaunchDaemons/${LABEL}.plist"
INSTALL_DIR="/usr/local/libexec/dell-vostro3520-service-watchdog"

/bin/launchctl bootout "system/$LABEL" >/dev/null 2>&1 || true
/bin/rm -f "$PLIST_DEST"
/bin/rm -rf "$INSTALL_DIR"

echo "Removed watchdog. The EFI backup at /Volumes/GBOS/ServiceWatchdog, if present, was left untouched."
