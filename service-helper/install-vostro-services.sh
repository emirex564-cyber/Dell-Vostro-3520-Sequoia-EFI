#!/bin/bash
# Run as the logged-in Intel Mac user; sudo only for system services.
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == x86_64 && $EUID != 0 ]] || { echo 'Run without sudo on Intel macOS'; exit 1; }
cd "$(dirname "$0")"
for f in wifi-recovery.sh audio-install.sh ota-preferences.sh; do [[ -f "$f" ]] || exit 1; done
for c in git cargo ipsw xcrun python3; do command -v "$c" >/dev/null || { echo "Missing prerequisite: $c"; exit 1; }; done
xcrun --find swiftc >/dev/null
src="$HOME/Developer/Vostro-Attesor"
[[ ! -e "$src" ]] || { echo "Existing source directory: $src; move it before reinstalling."; exit 1; }
mkdir -p "$HOME/Developer"
git clone https://github.com/TheNightlyGod/Attesor.git "$src"
echo "Review upstream source at $src before continuing."
read -r -p 'Build upstream headless engine and download Apple ARM64 cache? [y/N] ' answer
[[ "$answer" == y || "$answer" == Y ]] || exit 1
(cd "$src"; PREFIX="$HOME/bin" bash scripts/install.sh; bash scripts/fetch-sysroot.sh "$(sw_vers -productVersion)" Mac14,2)
# Only explicit, user-selected copies are wrapped; original signed apps remain untouched.
mkdir -p "$HOME/Applications/Vostro ARM64"
echo 'Enter paths of ARM64-only .app bundles to enable Finder launching; blank finishes.'
while true; do
  read -r -p 'App path: ' app
  [[ -n "$app" ]] || break
  app="${app%/}"
  [[ -d "$app" && "$app" == *.app ]] || { echo 'Invalid app'; continue; }
  exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist") || continue
  [[ "$exe" != */* && -n "$exe" ]] || continue
  archs=$(lipo -archs "$app/Contents/MacOS/$exe" 2>/dev/null) || continue
  [[ " $archs " != *" x86_64 "* && ( " $archs " == *" arm64 "* || " $archs " == *" arm64e "* ) ]] || { echo 'Not ARM64-only; skipping'; continue; }
  copy="$HOME/Applications/Vostro ARM64/$(basename "$app")"
  [[ ! -e "$copy" ]] || { echo 'Copy already exists; skipping'; continue; }
  ditto "$app" "$copy"
  # Explicit flags avoid upstream app-specific sandbox disabling defaults.
  ATTESOR_NO_RELOAD_LAUNCHER=1 bash "$HOME/bin/attesor-wrap" --flags "--no-gpu" "$copy"
done
sudo bash wifi-recovery.sh install
bash audio-install.sh install
sudo bash ota-preferences.sh disable
echo 'Installed services. Open wrapped copies in ~/Applications/Vostro ARM64.'
