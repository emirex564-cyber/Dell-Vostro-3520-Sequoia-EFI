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
mkdir -p "$HOME/bin/gpu"
for f in attesor attesor-shim attesor-wrap ipsw fetch-sysroot.sh; do
  install -m 755 "bin/$f" "$HOME/bin/$f"
done
ditto bin/gpu "$HOME/bin/gpu"
echo 'Services installed. Attesor headless engine installed.'
