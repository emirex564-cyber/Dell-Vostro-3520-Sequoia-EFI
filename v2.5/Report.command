#!/bin/bash
set -eu
cd "$(dirname "$0")"
umask 077
f="$HOME/Desktop/Vostro-25-$(date +%Y%m%d-%H%M%S).txt"
{
sw_vers
bin/vostro-hdmi
ioreg -p IOUSB -l -w0 | awk '/\+-o /{v=p=0} /"idVendor" = 3034$/{v=1} /"idProduct" = 51241$/{p=1} v&&p{ok=1} END{print "Realtek USB present:",ok?"yes":"no"}'
pgrep -x bluetoothd >/dev/null && echo "bluetoothd running" || echo "bluetoothd missing"
ioreg -l -w0 | grep -E '"(WEXEDPBlank|WEXEDPBlankReady|IOFBOnline|IOFBDependentIndex|IOFBDisplayPortTrainingError|hda-gfx|IOFBCurrentPixelClock|IOFBCurrentPixelCount|RealtekFirmwareLoaded)" =' | cut -c1-180 || :
system_profiler SPAudioDataType SPDisplaysDataType -english | grep -Ei 'Transport:|Connection Type:|Resolution:|Main Display:|Online:|HDMI|DisplayPort|Output Channels:' || :
kmutil showloaded 2>/dev/null | grep -Ei 'WhateverXe|CS8409|AppleHDA|AppleIntelTGL|AppleGFXHDA|RealtekBluetoothFirmware|RTL88WiFi|BlueToolFixup' || :
/usr/bin/log show --last 15m --style compact --predicate 'process == "kernel" AND (eventMessage CONTAINS "RTL88WiFi:" OR eventMessage CONTAINS "RealtekBluetoothFirmware:" OR eventMessage CONTAINS "rtw88:" OR eventMessage CONTAINS "WhateverXe")' 2>/dev/null | awk '/timeout|timed out/{t++} /fail|error/{f++} /wifi_only/{w++} /coexistence setting/{c++} /firmware upload aborted/{a++} END{print "Last 15m kernel log matches (visibility varies): timeouts",t+0,"errors",f+0,"wifi_only",w+0,"coex",c+0,"aborted",a+0}'
} > "$f" 2>&1
echo "Review before sharing: $f"
