#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $EUID != 0 && $(uname -m) == x86_64 ]] || { echo "Run on the Intel Dell without sudo."; exit 1; }
echo "Install Sequoia first, then upgrade to Tahoe 26.7.4. Keep a bootable USB EFI."
echo "Updating the internal EFI profile, DellPanel, XeSpeakers, service watchdog, Bluetooth audio helper and Attesor."
bash Fullscreen.command check
bash sesekle.sh check
for f in Profile.plist bin/audio-helper bin/attesor bin/attesor-shim bin/attesor-wrap bin/ipsw bin/fetch-sysroot.sh bin/gpu service-watchdog/install.sh service-helper/original-services.sh; do
    [[ -e "$f" ]] || { echo "Missing $f. Extract the complete release ZIP."; exit 1; }
done
sudo /bin/bash "$PWD/EFI.sh" install
label=com.emirex.vostro.hdmi
if launchctl print "gui/$UID/$label" >/dev/null 2>&1; then launchctl bootout "gui/$UID/$label"; fi
rm -f "$HOME/Library/LaunchAgents/$label.plist" "$HOME/Library/Application Support/VostroHDMI/vostro-hdmi"
bash Fullscreen.command install
bash service-helper/original-services.sh bundled
if ! bash sesekle.sh; then
    echo "Audio installation or detection incomplete. Restart and check Sound. Run Install-Audio.command again if needed."
    exit 1
fi
echo "Restart from the internal EFI to load the updated profile."
