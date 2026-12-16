#!/bin/bash
# Dell Vostro 3520 - macOS Sequoia update preferences.
# This does NOT modify EFI, SIP, SSV or protected system services.
set -euo pipefail
[[ $(uname -s) == Darwin ]] || { echo 'macOS only' >&2; exit 1; }
[[ ${EUID:-999} == 0 ]] || { echo "Use sudo: sudo bash $0 disable|enable|status" >&2; exit 1; }
PREF=/Library/Preferences/com.apple.SoftwareUpdate
BACKUP=/var/db/com.emirex.vostro.softwareupdate-backup.txt
keys=(AutomaticCheckEnabled AutomaticDownload AutomaticallyInstallMacOSUpdates AutomaticallyInstallAppUpdates)
status() {
  for key in "${keys[@]}"; do
    echo "[$key]"
    /usr/bin/defaults read "$PREF" "$key" 2>/dev/null || echo '(not set)'
  done
  echo 'System data files and critical security updates are deliberately not disabled.'
  echo 'GUI: System Settings > General > Software Update > Automatic Updates'
}
disable() {
  if [[ ! -e "$BACKUP" ]]; then
    /bin/mkdir -p /var/db
    umask 077
    tmp=$(mktemp "${BACKUP}.XXXXXX")
    for key in "${keys[@]}"; do
      value=$(/usr/bin/defaults read "$PREF" "$key" 2>/dev/null) || value=unset
      case "$value" in 1|0|unset) ;; *) rm -f "$tmp"; exit 1;; esac
      printf '%s=%s\n' "$key" "$value" >> "$tmp"
    done
    mv "$tmp" "$BACKUP"
  fi
  for key in "${keys[@]}"; do
    /usr/bin/defaults write "$PREF" "$key" -bool false
  done
  /usr/bin/killall cfprefsd 2>/dev/null || true
  echo 'Automatic macOS checking/downloading/install preference disabled. Manual update remains possible.'
  echo 'Critical security and system data updates are NOT disabled.'
  status
}
enable() {
  if [[ ! -f "$BACKUP" ]]; then
    echo 'No earlier state recorded: refusing to guess prior update preferences.' >&2
    exit 1
  fi
  for key in "${keys[@]}"; do
    value=$(sed -n "s/^$key=//p" "$BACKUP")
    case "$value" in
      unset) /usr/bin/defaults delete "$PREF" "$key" 2>/dev/null || true ;;
      1|0) /usr/bin/defaults write "$PREF" "$key" -bool "$value" ;;
      *) echo "Invalid backup"; exit 1 ;;
    esac
  done
  /usr/bin/killall cfprefsd 2>/dev/null || true
  echo "Restored pre-disable preferences. Backup preserved: $BACKUP"
  status
}
case "${1:-}" in
  status) status ;;
  disable) disable ;;
  enable) enable ;;
  *) echo "Usage: sudo bash ota-preferences.sh status|disable|enable" >&2; exit 2 ;;
esac
