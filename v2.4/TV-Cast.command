#!/bin/bash
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
tmp=$(mktemp -d)
pids=""
cleanup(){
    for pid in $pids; do kill -TERM "$pid" 2>/dev/null || :; done
    sleep 1
    for pid in $pids; do kill -KILL "$pid" 2>/dev/null || :; wait "$pid" 2>/dev/null || :; done
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP
echo 'Scanning for Google Cast and AirPlay for 8 seconds. Connect the TV and Dell to the same LAN.'
for protocol in _googlecast _airplay; do
    /usr/bin/dns-sd -B "$protocol._tcp" local. > "$tmp/$protocol" 2>&1 &
    pids="$pids $!"
done
sleep 8
for protocol in _googlecast _airplay; do
    echo "$protocol"
    awk '$2=="Add" {found=1;for(i=7;i<=NF;i++)printf "%s ",$i;print ""} END{if(!found)print "No announcements detected."}' "$tmp/$protocol"
done
echo 'Chrome needs Local Network permission and Screen & System Audio Recording for desktop casting. Restart Chrome and use Cast. macOS Screen Mirroring requires AirPlay.'
