#!/bin/bash
set -eu
cd "$(dirname "$0")"
bin/vostro-hdmi
file="$HOME/Desktop/Vostro-HDMI-$(date +%Y%m%d-%H%M%S).txt"
umask 077
{
    sw_vers
    bin/vostro-hdmi
    system_profiler SPDisplaysDataType SPAudioDataType | grep -Ei 'HDMI|DisplayPort|Resolution|Online|Metal|Transport|Çözünürlük|Çevrimiçi|Çıkış|Output|Hertz|Hz' || :
    ioreg -l -w0 | grep -E '"(WhateverXeFirmwarePorts|WhateverXeFirmwarePortRecords|N97OutputWiring|N97FBFirstResourceFault|WEXV11WM2PPCInfo|connector-type|hda-gfx|IOFBOnline|IOFBDependentIndex|IOFBDisplayPortTrainingError)" =' | cut -c1-550 || :
    kmutil showloaded 2>/dev/null | grep -Ei 'WhateverXe|CS8409|AppleHDA|AppleIntelTGL|AppleGFXHDA' || :
    pkgutil --pkg-info org.b00t0x.WhateverXe.Sequoia || :
} > "$file" 2>&1
echo "Kayıt: $file"
open 'x-apple.systempreferences:com.apple.Displays-Settings.extension' || true
