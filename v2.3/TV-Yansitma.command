#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo 'Android TV ve Dell aynı yerel ağda olmalı. Google Cast ve AirPlay duyuruları aranıyor…'
for protocol in _googlecast _airplay; do
    /usr/bin/dns-sd -B "$protocol._tcp" local. > "$tmp/$protocol" 2>&1 &
    echo "$!" >> "$tmp/pids"
done
sleep 8
while read -r pid; do kill -INT "$pid" 2>/dev/null || true; done < "$tmp/pids"
wait || true
for protocol in _googlecast _airplay; do
    echo "$protocol"
    awk '$2=="Add" {found=1;for(i=7;i<=NF;i++)printf "%s ",$i;print ""} END{if(!found)print "Bu taramada duyuru görülmedi."}' "$tmp/$protocol"
done
echo "Chrome için Gizlilik ve Güvenlik > Yerel Ağ iznini aç. Tüm ekran için Ekran ve Sistem Sesi Kaydı iznini de ver. Chrome'u tamamen kapatıp aç."
echo "Chrome > ⋮ > Yayınla, kaydet ve paylaş > Yayınla > Kaynaklar > Ekranı yayınla."
echo "macOS Ekran Yansıtma için TV'de AirPlay alıcısını aç. Sadece Google Cast destekliyorsa Chrome'u kullan."
if defaults read com.google.Chrome EnableMediaRouter 2>/dev/null | grep -qx 0; then echo "Chrome EnableMediaRouter ilkesi kapalı. chrome://policy sayfasını kontrol et."; fi
open 'x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork' || open -b com.apple.systempreferences
