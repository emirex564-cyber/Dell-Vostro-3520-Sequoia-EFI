#!/bin/bash
set -euo pipefail
[[ $(uname -s) == Darwin && $EUID != 0 ]] || { echo "Run as logged-in macOS user, without sudo"; exit 1; }
dir="$(cd "$(dirname "$0")" && pwd)"
label=com.emirex.vostro.bluetooth-audio
dest="$HOME/Library/Application Support/VostroServiceHelper"
plist="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"
case "${1:-install}" in
install)
 mkdir -p "$dest" "$HOME/Library/LaunchAgents"
 /usr/bin/install -m 755 "$dir/../bin/audio-helper" "$dest/audio-helper"
 launchctl bootout "$domain/$label" 2>/dev/null || true
 /usr/libexec/PlistBuddy -c Clear "$plist" 2>/dev/null || true
 rm -f "$plist"
 /usr/libexec/PlistBuddy -c "Add :Label string $label" -c "Add :ProgramArguments array" -c "Add :ProgramArguments:0 string '$dest/audio-helper'" -c "Add :RunAtLoad bool true" -c "Add :KeepAlive bool true" "$plist"
 plutil -lint "$plist"
 launchctl bootstrap "$domain" "$plist"
 ;;
uninstall)
 launchctl bootout "$domain/$label" 2>/dev/null || true
 rm -f "$plist" "$dest/audio-helper"
 ;;
*) exit 2 ;;
esac
