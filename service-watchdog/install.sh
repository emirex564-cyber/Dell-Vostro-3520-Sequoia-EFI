#!/bin/bash
# Install the targeted watchdog on macOS. If GBOS is mounted as an EFI
# volume, also keep a copy of this package at /Volumes/GBOS/ServiceWatchdog.

set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    echo "Run this installer with sudo: sudo $0" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
EFI_VOLUME="${EFI_VOLUME:-/Volumes/GBOS}"
EFI_COPY="$EFI_VOLUME/ServiceWatchdog"
INSTALL_DIR="/usr/local/libexec/dell-vostro3520-service-watchdog"
PLIST_SOURCE="$SCRIPT_DIR/com.emirex.dell-vostro3520.service-watchdog.plist"
PLIST_DEST="/Library/LaunchDaemons/com.emirex.dell-vostro3520.service-watchdog.plist"
LABEL="com.emirex.dell-vostro3520.service-watchdog"

if [[ ! -f "$SCRIPT_DIR/watchdog.sh" || ! -f "$PLIST_SOURCE" ]]; then
    echo "Required watchdog files are missing from: $SCRIPT_DIR" >&2
    exit 1
fi

# Keep a copy on the requested EFI volume, but never modify EFI/OC or config.plist.
if [[ -d "$EFI_VOLUME/EFI/OC" ]]; then
    if [[ "$SCRIPT_DIR" != "$EFI_COPY" ]]; then
        if /bin/mkdir -p "$EFI_COPY" && /usr/bin/ditto "$SCRIPT_DIR" "$EFI_COPY"; then
            echo "Package copy saved to: $EFI_COPY"
        else
            echo "WARNING: could not copy the package to $EFI_COPY; continuing with macOS installation." >&2
        fi
    else
        echo "Running from the EFI backup copy; no second copy was needed."
    fi
else
    echo "EFI volume not detected at $EFI_VOLUME (expected EFI/OC); skipping EFI copy."
fi

/usr/bin/install -d -o root -g wheel -m 755 "$INSTALL_DIR"
/usr/bin/install -o root -g wheel -m 755 \
    "$SCRIPT_DIR/watchdog.sh" "$INSTALL_DIR/watchdog.sh"
/usr/bin/install -o root -g wheel -m 644 \
    "$PLIST_SOURCE" "$PLIST_DEST"

/bin/launchctl bootout "system/$LABEL" >/dev/null 2>&1 || true
/bin/launchctl bootstrap system "$PLIST_DEST"
/bin/launchctl kickstart -k "system/$LABEL"

if /bin/launchctl print "system/$LABEL" >/dev/null 2>&1; then
    echo "Installed and started: $LABEL"
    echo "Monitored services: coreaudiod and bluetoothd only."
else
    echo "Installation completed, but launchd verification failed." >&2
    exit 1
fi
