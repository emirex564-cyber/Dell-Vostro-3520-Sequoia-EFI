#!/bin/bash
# macOS-only recovery helper; no EFI access.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
label=com.emirex.vostro.wifi-recovery
base=/usr/local/libexec/vostro-wifi-recovery
plist=/Library/LaunchDaemons/$label.plist
state=/var/db/$label
check() {
  local dev power route gw n=0 last=0 now
  dev=$(networksetup -listallhardwareports | awk '/^Hardware Port: (Wi-Fi|AirPort)$/ {f=1;next} /^Hardware Port:/ {f=0} f && /^Device:/ {print $2;exit}')
  [[ -n "$dev" ]] || return 0
  power=$(networksetup -getairportpower "$dev" 2>/dev/null || true)
  mkdir -p -m 700 "$state"
  [[ ! -f "$state/status" ]] || read -r n last < "$state/status" || true
  [[ "$n" =~ ^[0-9]+$ && "$last" =~ ^[0-9]+$ ]] || { n=0; last=0; }
  route=$(route -n get default 2>/dev/null || true)
  local iface
  iface=$(awk '/interface:/ {print $2;exit}' <<< "$route")
  if [[ "$power" != *": On" || ( -n "$iface" && "$iface" != "$dev" ) ]]; then
    echo "0 $last" > "$state/status"; return 0
  fi
  # Only recover an associated network, not a deliberately disconnected radio.
  if ! networksetup -getairportnetwork "$dev" 2>/dev/null | grep -q '^Current Wi-Fi Network:'; then
    echo "0 $last" > "$state/status"; return 0
  fi
  # Internet probes, not gateway reachability alone. No DNS-only reset.
  if curl --interface "$dev" --connect-timeout 3 --max-time 5 -fsS -o /dev/null https://www.apple.com/library/test/success.html ||
     curl --interface "$dev" --connect-timeout 3 --max-time 5 -fsS -o /dev/null https://1.1.1.1/; then
    echo "0 $last" > "$state/status"; return 0
  fi
  now=$(date +%s); n=$((n+1))
  echo "$n $last" > "$state/status"
  (( n >= 3 && now-last >= 180 )) || return 0
  [[ "$(networksetup -getairportpower "$dev")" == *": On" ]] || return 0
  echo "0 $now" > "$state/status"
  logger -t "$label" "Repeated internet probe failures; cycling $dev"
  trap 'networksetup -setairportpower "$dev" on || true' EXIT
  networksetup -setairportpower "$dev" off
  sleep 2
  networksetup -setairportpower "$dev" on
  trap - EXIT
}
[[ $(uname -s) == Darwin && $EUID == 0 ]] || { echo "Run on macOS with sudo"; exit 1; }
case "${1:-}" in
 check) check ;;
 install)
  install -d -o root -g wheel -m 755 /usr/local/libexec
  install -o root -g wheel -m 755 "$0" "$base"
  cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Label</key><string>$label</string><key>ProgramArguments</key><array><string>$base</string><string>check</string></array><key>StartInterval</key><integer>20</integer><key>RunAtLoad</key><true/></dict></plist>
EOF
  chown root:wheel "$plist"; chmod 644 "$plist"; plutil -lint "$plist"
  launchctl bootout system/$label 2>/dev/null || true
  launchctl bootstrap system "$plist"
 ;;
 uninstall) launchctl bootout system/$label 2>/dev/null || true; rm -f "$plist" "$base" ;;
 *) echo "Usage: sudo bash wifi-recovery.sh install|uninstall|check"; exit 2 ;;
esac
