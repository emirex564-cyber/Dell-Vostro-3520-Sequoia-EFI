# Dell Vostro 3520 — macOS Sequoia / OpenCore

Intel Core i5-1235U · Intel UHD 8086:4628 · NCP005F · Realtek 0BDA:C829 · Cirrus 1013:8409

Hardware owner's report: the internal display and Bluetooth connectivity work on the Sequoia desktop when booting OpenCore from USB. The internal speaker output was detected. Audio playback, microphone, sleep/wake, other connectivity and booting from the internal SSD have not been independently verified.

## EFI preparation

This repository provides an `EFI/OC/config.plist` with personal SMBIOS information removed, along with a SHA-256 manifest of the required files. Third-party binaries must be obtained separately.

To assemble the EFI from a local component tree:

```bash
python3 prepare-efi.py /path/to/source/EFI /path/to/new/EFI
```

The tool does not merge files from multiple source trees. First arrange the files listed in `files.json` in a single source directory. The destination must be a new directory.

Before booting, enter your own SystemSerialNumber, MLB, SystemUUID and six-byte ROM for MacBookPro16,2 under PlatformInfo > Generic in the destination config.plist. Do not publish the shared template after entering personal values.

## Components and references

- **WhateverXe V12-Dell:** `pedrovrs301-gif/dell-inspiron-3520-i5-1235u-sequoia`, `v12-dell-sequoia-2026.11.18`. This configuration applies the 4628 framebuffer fix through OpenCore Kernel/Patch.
- **Bluetooth:** `Yangcheng811/RealtekBluetoothFirmware-RTL8821C`. Use `bluetooth-changes.patch` and `bluetooth-revision.txt` to apply the patch to the specified source revision, then run `bash build.sh`. Place the resulting kext directory as `RTL8821C-Dell.kext`. Different compilers may produce different hashes.
- **Audio:** `henriquejsza/VostroXe`, `0be35551395f9cd331ccda90020adf7459c4a4dd`. Internal speakers require the XeSpeakers HAL inside macOS in addition to CS8409HDA.kext. WhateverXe Graphics must also be installed separately on the system.

Obtain system components, including IO80211FamilyLegacy and IOSkywalkFamily, from sources you are authorized to use. The manifest contains fingerprints of the versions that worked on GBOS.

## Windows gaming

An experimental native Intel Manker Wine port is available from [GitHub Releases](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases). No paid CrossOver license is required; a compatible Wine runtime must be installed separately. Gameplay and GPU acceleration have not been independently verified.
