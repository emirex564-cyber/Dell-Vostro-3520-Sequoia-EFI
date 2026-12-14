#!/bin/bash
# Dell Vostro 3520 Hackintosh: recover only CoreAudio and Bluetooth launchd jobs.
# Runs as root from a LaunchDaemon. It never restarts the computer or unrelated services.

set -u
PATH="/usr/bin:/bin:/usr/sbin:/sbin"

LOG_TAG="DellVostro3520ServiceWatchdog"
LAUNCHCTL="/bin/launchctl"
PGREP="/usr/bin/pgrep"
LOGGER="/usr/bin/logger"

log() {
    "$LOGGER" -t "$LOG_TAG" "$1" 2>/dev/null || true
}

service_is_disabled() {
    local label="$1"
    local state

    # macOS 13+ prints "disabled"; older releases print "true".
    state="$("$LAUNCHCTL" print-disabled system 2>/dev/null | \
        /usr/bin/awk -v key="\"${label}\"" '$1 == key { print $3; exit }')"

    [[ "$state" == "disabled" || "$state" == "true" ]]
}

service_is_registered() {
    "$LAUNCHCTL" print "system/$1" >/dev/null 2>&1
}

process_is_running() {
    "$PGREP" -x "$1" >/dev/null 2>&1
}

ensure_service() {
    local label="$1"
    local plist_path="$2"
    local process_name="$3"

    if [[ ! -f "$plist_path" ]]; then
        log "ERROR: expected Apple launchd plist is missing: $plist_path"
        return 1
    fi

    if service_is_disabled "$label"; then
        if "$LAUNCHCTL" enable "system/$label" >/dev/null 2>&1; then
            log "Re-enabled disabled service: $label"
        else
            log "ERROR: could not re-enable service: $label"
            return 1
        fi
    fi

    if ! service_is_registered "$label"; then
        if "$LAUNCHCTL" bootstrap system "$plist_path" >/dev/null 2>&1; then
            log "Bootstrapped missing service: $label"
        elif ! service_is_registered "$label"; then
            log "ERROR: could not bootstrap service: $label"
            return 1
        fi
    fi

    # Do not restart a healthy process. If it is absent, kickstart only this
    # specific Apple service. CoreAudio is intentionally kept available as
    # requested, even though macOS may otherwise allow it to idle-exit.
    if ! process_is_running "$process_name"; then
        if "$LAUNCHCTL" kickstart "system/$label" >/dev/null 2>&1; then
            log "Started stopped service: $label ($process_name)"
        else
            log "ERROR: launchd could not start service: $label"
            return 1
        fi
    fi

    return 0
}

status=0
ensure_service \
    "com.apple.audio.coreaudiod" \
    "/System/Library/LaunchDaemons/com.apple.audio.coreaudiod.plist" \
    "coreaudiod" || status=1

ensure_service \
    "com.apple.bluetoothd" \
    "/System/Library/LaunchDaemons/com.apple.bluetoothd.plist" \
    "bluetoothd" || status=1

exit "$status"
