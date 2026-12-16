#!/bin/bash
# Optional macOS Wi-Fi recovery for Dell Vostro 3520 / RTL88WiFi.
# Only power-cycles Wi-Fi after 3 failed checks AND a 30-minute cooldown.
# Never touches Bluetooth, VPNs, Ethernet, DNS settings, or third-party kexts.
set -u
PATH=/usr/bin:/bin:/usr/sbin:/sbin
LABEL=com.emirex.dell-vostro3520.wifi-watchdog
INSTALL=/usr/local/libexec/dell-vostro3520-wifi-watchdog.sh
PLIST=/Library/LaunchDaemons/$LABEL.plist
STATE_DIR=/var/db/dell-vostro3520-wifi-watchdog
STATE_FILE=$STATE_DIR/state
MIN_INTERVAL=1800
FAILURES_REQUIRED=3

log() { /usr/bin/logger -t DellVostro3520WiFiWatchdog "$*" 2>/dev/null || true; echo "$*"; }
need_root() { if [[ ${EUID:-999} -ne 0 ]]; then echo 'Run with sudo.' >&2; exit 1; fi; }

get_wifi_device() {
    /usr/sbin/networksetup -listallhardwareports 2>/dev/null | /usr/bin/awk '
        /^Hardware Port: (Wi-Fi|AirPort)$/ { wanted=1; next }
        wanted && /^Device: / { print $2; exit }
        /^Hardware Port:/ { wanted=0 }
    '
}

persist() {
    /bin/mkdir -p -m 700 "$STATE_DIR"
    /bin/chmod 700 "$STATE_DIR"
    /usr/bin/printf '%s %s %s\n' "$failures" "$last_reset" "$last_check" > "$STATE_FILE"
    /bin/chmod 600 "$STATE_FILE"
}

check() {
    need_root
    for tool in /usr/sbin/networksetup /usr/sbin/ipconfig /sbin/route /sbin/ping /usr/bin/curl; do
        [[ -x $tool ]] || { log "Missing tool: $tool"; return 1; }
    done
    local iface gateway default_iface ip now failures last_reset last_check power
    iface=$(get_wifi_device)
    [[ -n $iface ]] || { log 'No Wi-Fi device; skipping.'; return 0; }
    power=$(/usr/sbin/networksetup -getairportpower "$iface" 2>/dev/null || true)
    [[ $power == *': On' ]] || { log 'Wi-Fi is disabled; respecting user choice.'; return 0; }
    default_iface=$(/sbin/route -n get default 2>/dev/null | /usr/bin/awk '/interface:/{print $2;exit}')
    [[ $default_iface == "$iface" ]] || { log 'Default route is not Wi-Fi (or VPN present); skipping.'; return 0; }
    ip=$(/usr/sbin/ipconfig getifaddr "$iface" 2>/dev/null || true)
    [[ -n $ip ]] || { log 'Wi-Fi has no IPv4; skipping to avoid resetting an unassociated interface.'; return 0; }
    gateway=$(/sbin/route -n get default 2>/dev/null | /usr/bin/awk '/gateway:/{print $2;exit}')
    [[ -n $gateway ]] || { log 'No default gateway; skipping.'; return 0; }

    failures=0; last_reset=0; last_check=0
    if [[ -f $STATE_FILE ]]; then
        read -r failures last_reset last_check < "$STATE_FILE" || true
        [[ $failures =~ ^[0-9]+$ ]] || failures=0
        [[ $last_reset =~ ^[0-9]+$ ]] || last_reset=0
        [[ $last_check =~ ^[0-9]+$ ]] || last_check=0
    fi
    now=$(/bin/date +%s)
    # A pause greater than five minutes breaks the consecutive-failure streak.
    if [[ $((now - last_check)) -gt 300 ]]; then failures=0; fi
    last_check=$now
    # Probe independent paths. A responding gateway OR external address OR HTTPS
    # indicates this is not a confirmed radio failure. Avoid blind toggles.
    if /sbin/ping -n -c 1 -W 1000 "$gateway" >/dev/null 2>&1 || \
       /sbin/ping -n -c 1 -W 1000 1.1.1.1 >/dev/null 2>&1 || \
       /usr/bin/curl --interface "$iface" -fsS --connect-timeout 3 --max-time 6 \
         --output /dev/null https://www.apple.com/library/test/success.html; then
        if [[ $failures -gt 0 ]]; then log 'Connectivity restored; clearing failure streak.'; fi
        failures=0; persist; return 0
    fi

    failures=$((failures + 1))
    if [[ $failures -lt $FAILURES_REQUIRED ]]; then
        log "Wi-Fi checks failed ($failures/$FAILURES_REQUIRED); not touching radio."
        persist; return 0
    fi
    if [[ $((now - last_reset)) -lt $MIN_INTERVAL ]]; then
        log 'Wi-Fi unreachable but cooldown active; no reset.'
        persist; return 0
    fi
    # Only the Wi-Fi radio is cycled. May momentarily disrupt nearby BT traffic.
    log "Wi-Fi unreachable on $iface for $failures checks; cycling Wi-Fi radio."
    last_reset=$now; failures=0; persist
    if /usr/sbin/networksetup -setairportpower "$iface" off; then
        RECOVER_IFACE=$iface
        trap '/usr/sbin/networksetup -setairportpower "$RECOVER_IFACE" on >/dev/null 2>&1 || true' EXIT
        /bin/sleep 2
        if /usr/sbin/networksetup -setairportpower "$iface" on; then
            trap - EXIT
            log 'Wi-Fi radio powered back on.'
        else
            log 'ERROR: failed to restore Wi-Fi power.'; return 1
        fi
    else
        log 'ERROR: could not power off Wi-Fi.'; return 1
    fi
}

install_service() {
    need_root
    [[ "$(/usr/bin/uname -s)" == Darwin ]] || { echo 'macOS only' >&2; exit 1; }
    /usr/bin/install -d -o root -g wheel -m 755 /usr/local/libexec
    /usr/bin/install -o root -g wheel -m 755 "$0" "$INSTALL"
    /bin/cat > "$PLIST" <<'PLIST_XML'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.emirex.dell-vostro3520.wifi-watchdog</string>
<key>ProgramArguments</key><array><string>/usr/local/libexec/dell-vostro3520-wifi-watchdog.sh</string><string>--check</string></array>
<key>RunAtLoad</key><true/>
<key>StartInterval</key><integer>120</integer>
<key>ProcessType</key><string>Background</string>
</dict></plist>
PLIST_XML
    /usr/sbin/chown root:wheel "$PLIST"
    /bin/chmod 644 "$PLIST"
    /usr/bin/plutil -lint "$PLIST" || exit 1
    /bin/launchctl bootout "system/$LABEL" >/dev/null 2>&1 || true
    /bin/launchctl bootstrap system "$PLIST"
    log "Installed optional Wi-Fi watchdog ($LABEL)."
}

uninstall_service() {
    need_root
    /bin/launchctl bootout "system/$LABEL" >/dev/null 2>&1 || true
    /bin/rm -f "$PLIST" "$INSTALL"
    log 'Uninstalled Wi-Fi watchdog. State preserved under /var/db.'
}

case "${1:---help}" in
 --check) check ;;
 --install) install_service ;;
 --uninstall) uninstall_service ;;
 --help|-h) echo 'Usage: sudo bash wifi-watchdog.sh --install|--uninstall|--check' ;;
 *) echo 'Unknown argument' >&2; exit 2 ;;
esac
