#!/bin/bash
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == x86_64 && $EUID != 0 ]] || { echo 'Run without sudo on Intel macOS'; exit 1; }
root="$(cd "$(dirname "$0")" && pwd)"
[[ -d "$root/service-helper" ]] || root="$(dirname "$root")"
cd "$root"
for f in bin/audio-helper bin/attesor bin/attesor-shim bin/attesor-wrap bin/ipsw bin/fetch-sysroot.sh service-watchdog/install.sh; do
  [[ -f "$f" ]] || { echo "Missing $f; extract the complete Actions package."; exit 1; }
done
sudo -v
sudo bash service-watchdog/install.sh
sudo bash service-helper/wifi-recovery.sh uninstall
bash service-helper/audio-install.sh install
if [[ ${1:-} != bundled ]]; then sudo bash service-helper/ota-preferences.sh disable; fi
mkdir -p "$HOME/bin/gpu"
for f in attesor attesor-shim attesor-wrap ipsw fetch-sysroot.sh; do
  install -m 755 "bin/$f" "$HOME/bin/$f"
done
ditto bin/gpu "$HOME/bin/gpu"
echo 'Services installed. Attesor headless engine installed.'
if [[ ${1:-} == bundled ]]; then exit 0; fi
if ! find "$HOME/attesor-sysroot" -name dyld_shared_cache_arm64e -type f 2>/dev/null | grep -q .; then
  read -r -p 'Download Apple ARM64 cache (several GB)? [y/N] ' answer
  if [[ "$answer" == y || "$answer" == Y ]]; then
    bash "$HOME/bin/fetch-sysroot.sh" "$(sw_vers -productVersion)" Mac14,2
  else
    echo 'ARM64 execution requires the cache; other services remain installed.'
    exit 0
  fi
fi
mkdir -p "$HOME/Applications/Vostro ARM64"
echo 'Enter trusted ARM64-only app paths to create Finder-launchable copies; blank finishes.'
while true; do
  read -r -p 'App path: ' app || break
  [[ -n "$app" ]] || break
  app="${app%/}"
  [[ -d "$app" && "$app" == *.app ]] || continue
  exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist") || continue
  [[ -n "$exe" && "$exe" != */* ]] || continue
  info=$(/usr/bin/file -b "$app/Contents/MacOS/$exe") || continue
  [[ "$info" == *arm64* && "$info" != *x86_64* && "$info" == *Mach-O* ]] || { echo 'Not ARM64-only'; continue; }
  copy="$HOME/Applications/Vostro ARM64/$(basename "$app")"
  [[ ! -e "$copy" ]] || { echo 'Copy exists'; continue; }
  ditto "$app" "$copy"
  ATTESOR_NO_RELOAD_LAUNCHER=1 bash "$HOME/bin/attesor-wrap" --flags "--no-gpu" "$copy"
done
echo 'Done. No EFI changes.'
