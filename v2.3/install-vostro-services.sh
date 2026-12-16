#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
cd "$(dirname "$0")"
root=$(pwd -P)
label=com.emirex.vostro.hdmi
agent="$HOME/Library/LaunchAgents/$label.plist"
dest="$HOME/Library/Application Support/VostroHDMI"
domain="gui/$UID"
action=${1:-install}
if [ "$action" = check ]; then
    codesign --verify --strict bin/vostro-hdmi
    bin/vostro-hdmi check
    bash service-helper/efi.sh check "$2"
    exit 0
fi
[[ "$EUID" != 0 && "$(uname -m)" = x86_64 && "$(sw_vers -productVersion)" = 15.* ]] || { echo "Dell Sequoia masaüstünde sudo olmadan çalıştır."; exit 1; }
case "$action" in
    services) exec bash service-helper/original-services.sh ;;
    restore)
        launchctl bootout "$domain/$label" 2>/dev/null || true
        if [ -f "$agent" ]; then unlink "$agent"; fi
        if [ -f "$dest/vostro-hdmi" ]; then unlink "$dest/vostro-hdmi"; fi
        sudo /bin/bash "$root/service-helper/efi.sh" restore
        exit 0 ;;
    install) ;;
    *) exit 2 ;;
esac
codesign --verify --strict bin/vostro-hdmi
bin/vostro-hdmi check
mkdir -p "$dest" "$HOME/Library/LaunchAgents"
stage=$(mktemp -d "$dest/.setup.XXXXXX")
trap 'rm -rf "$stage"' EXIT
install -m 755 bin/vostro-hdmi "$stage/vostro-hdmi"
job="$stage/job.plist"
plutil -create xml1 "$job"
plutil -insert Label -string "$label" "$job"
plutil -insert ProgramArguments -xml '<array/>' "$job"
plutil -insert ProgramArguments.0 -string "$dest/vostro-hdmi" "$job"
plutil -insert ProgramArguments.1 -string watch "$job"
plutil -insert RunAtLoad -bool YES "$job"
plutil -insert KeepAlive -bool YES "$job"
plutil -insert LimitLoadToSessionType -string Aqua "$job"
plutil -lint "$job"
echo "Dahili OpenCore yapılandırması yedeklenecek ve HDMI ses eşleştirmesi eklenecek."
sudo /bin/bash "$root/service-helper/efi.sh" install
launchctl bootout "$domain/$label" 2>/dev/null || true
mv -f "$stage/vostro-hdmi" "$dest/vostro-hdmi"
mv -f "$job" "$agent"
launchctl bootstrap "$domain" "$agent"
sleep 2
launchctl print "$domain/$label" | grep 'state = running' >/dev/null
bin/vostro-hdmi
echo "HDMI yardımcısı çalışıyor. HDMI kablosunu takıp TV girişini seç ve Dell'i yeniden başlat."
echo "Mevcut Vostro servislerini de kurmak için Vostro-Services.command dosyasını aç."
bash TV-Yansitma.command
