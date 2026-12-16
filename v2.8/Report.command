#!/bin/bash
set -eu
umask 077
file="$HOME/Desktop/Vostro-Tahoe-$(date +%Y%m%d-%H%M%S).txt"
{
sw_vers
uname -r
kmutil showloaded 2>/dev/null | grep -Ei 'Lilu|WhateverXe|AMFIAnchor|AMFIPass|IO80211FamilyLegacy|RTL88WiFi|IOSkywalkFamily|AppleIntelTGL' || :
system_profiler SPDisplaysDataType -english | grep -iE 'Metal|Chipset|VRAM|Device ID|Vendor|Resolution' || :
networksetup -listallhardwareports | awk '/Hardware Port: (Wi-Fi|AirPort)/ {getline;print "Wi-Fi interface:",$2}'
pkgutil --pkgs | grep -iE 'whateverxe|b00t0x' || :
} > "$file" 2>&1
echo "Review before sharing: $file"
