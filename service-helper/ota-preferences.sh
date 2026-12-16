#!/bin/bash
# Dell Vostro 3520 - macOS Sequoia update preferences.
# This does NOT modify EFI, SIP, SSV or protected system services.
set -euo pipefail
[[ $(uname -s) == Darwin ]] || { echo 'macOS only' >&2; exit 1; }
[[ ${EUID:-999} == 0 ]] || { echo "Use sudo: sudo bash $0 disable|enable|status" >&2; exit 1; }
PREF=/Library/Preferences/com.apple.SoftwareUpdate
BACKUP=/var/db/com.emirex.vostro.softwareupdate-backup.plist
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
    /usr/bin/python3 - "$PREF" "$BACKUP" <<'PY'
import os, plistlib, subprocess, sys
source, output = sys.argv[1:]
keys = ["AutomaticCheckEnabled","AutomaticDownload","AutomaticallyInstallMacOSUpdates","AutomaticallyInstallAppUpdates"]
values = {}
for key in keys:
    run = subprocess.run(["/usr/bin/defaults","read",source,key],capture_output=True,text=True)
    values[key] = None if run.returncode else run.stdout.strip()
with open(output, "wb") as stream:
    plistlib.dump(values,stream)
os.chmod(output,0o600)
PY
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
  /usr/bin/python3 - "$PREF" "$BACKUP" <<'PY'
import plistlib, subprocess, sys
source, backup = sys.argv[1:]
with open(backup,"rb") as stream: settings=plistlib.load(stream)
for key,value in settings.items():
    if value is None:
        subprocess.run(["/usr/bin/defaults","delete",source,key],check=False,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    else:
        subprocess.run(["/usr/bin/defaults","write",source,key,"-bool","true" if value.lower() in ("1","yes","true") else "false"],check=True)
PY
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
