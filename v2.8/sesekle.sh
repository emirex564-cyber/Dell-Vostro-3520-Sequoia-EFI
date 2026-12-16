#!/bin/bash
# XeSpeakers for Intel Tahoe and Sequoia
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

base=$(cd "$(dirname "$0")" && pwd -P)
archive="$base/XeSpeakers.zip"
expected=d1b9f46279d32162555c43ffd9541b9ddec0de4a05f6a955188cb43d5f4b393f
verify_bundle() {
    codesign --verify --strict "$1" &&
    [ "$(plutil -extract CFBundleIdentifier raw -o - "$1/Contents/Info.plist")" = local.xe.XeSpeakers ]
}
verify_archive() {
    local digest
    digest=$(shasum -a 256 "$1") && [ "${digest%% *}" = "$expected" ] || die "XeSpeakers.zip checksum mismatch."
}
[ -f "$archive" ] || die "Keep XeSpeakers.zip next to this script."
case "${1:-}" in
    check|kontrol)
        verify_archive "$archive"
        unzip -tq "$archive"
        echo "Audio archive verified."
        exit 0 ;;
    "") ;;
    *) die "Usage: bash sesekle.sh [check]" ;;
esac
case "$(sw_vers -productVersion)" in 15.*|26.*) ;; *) die "Run on Intel Tahoe or Sequoia." ;; esac
[ "$(uname -m)" = x86_64 ] && [ -d /System/Library/CoreServices/Finder.app ] || die "Run on the Intel Dell desktop."
[ "$(id -u)" -eq 0 ] || exec sudo /bin/bash "$base/sesekle.sh"

hal=/Library/Audio/Plug-Ins/HAL
dest="$hal/XeSpeakers.driver"
mkdir -p "$hal"
stage=$(mktemp -d "$hal/.sesekle.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cp "$archive" "$stage/package.zip"
verify_archive "$stage/package.zip"
ditto -x -k "$stage/package.zip" "$stage"
new="$stage/XeSpeakers.driver"
verify_bundle "$new" || die "Invalid driver signature or identifier."
chown -R root:wheel "$new"
chmod -R a+rX,go-w "$new"
chmod 644 "$new/Contents/Info.plist"
if [ -e "$dest" ]; then
    backup=$(mktemp -d /Library/Audio/Plug-Ins/XeSpeakers-yedek.XXXXXX)
    mv "$dest" "$backup/"
    echo "Previous driver backup: $backup"
fi
if ! mv "$new" "$dest"; then
    if [ -n "${backup:-}" ]; then mv "$backup/XeSpeakers.driver" "$dest"; fi
    die "Could not install driver."
fi
verify_bundle "$dest" || die "Installed driver failed verification."
killall coreaudiod 2>/dev/null || true
for attempt in 1 2 3; do
    sleep 2
    if system_profiler SPAudioDataType > "$stage/devices.txt" && grep -Fq "Alto-falantes internos" "$stage/devices.txt"; then
        echo "Select Alto-falantes internos under System Settings > Sound > Output."
        exit 0
    fi
done
report="$base/ses-sonuc.txt"
{
    sw_vers
    echo "CS8409HDA service:"
    ioreg -r -c CS8409HDA -d 1 | head -8
    echo "Audio devices:"
    cat "$stage/devices.txt"
    echo "XeSpeakers logs:"
    /usr/bin/log show --last 3m --style compact --info --predicate 'subsystem == "local.xe.XeSpeakers" OR (process == "coreaudiod" AND eventMessage CONTAINS[c] "XeSpeakers")' | tail -60
} > "$report"
die "Internal output not detected. See $report"
