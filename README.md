<div align="center">

# Dell Vostro 3520 — macOS Sequoia

### They said it was impossible. I made it possible.

**12th Gen Intel · Alder Lake · OpenCore · macOS 15**

![macOS](https://img.shields.io/badge/macOS-Sequoia_15-000000?style=for-the-badge&logo=apple&logoColor=white)
![Intel](https://img.shields.io/badge/Intel-Core_i5--1235U-0071C5?style=for-the-badge&logo=intel&logoColor=white)
![OpenCore](https://img.shields.io/badge/Bootloader-OpenCore-24292F?style=for-the-badge)
![Status](https://img.shields.io/badge/Vostro_v2.5-HDMI_experimental-DA9325?style=for-the-badge)

**OpenCore for the Dell Vostro 3520 with Intel UHD 4628 graphics, Cirrus CS8409 audio and Realtek wireless hardware.**

[Hardware](#hardware-specifications) · [Compatibility](#whats-working) · [Installation](#efi-preparation) · [Bluetooth stability](#bluetooth-connection-stability) · [Service recovery](#automatic-audio-and-bluetooth-service-recovery) · [Windows gaming](#windows-gaming-without-crossover) · [Downloads](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases)

</div>

---

## v2.5 · Experimental display and Realtek update

[English instructions](v2.5/README.md) · [Türkçe](v2.5/README.tr.md)

The EFI template pairs graphics and audio and removes the optional WhateverXe eDP blanking flag. For the experimental Realtek builds add `--drivers /path/to/v2.5/drivers` to the EFI Creator command using the complete installer package. The repository contains the patches and verified hashes. Keep a bootable recovery USB. Do not apply the older installers over v2.5.

## Previous releases

### DellPanel 2.4.1 · Full-screen game workaround

[Download the patch and SHA-256 checksum](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.4.1) · [Source and instructions](v2.4.1/)

Install **after v2.4**. Extract DellPanel-2.4.1.zip and open `Install.command`. The small overlay stays active on the internal display across apps and Spaces. This may increase battery use. Minecraft and exclusive full-screen games still need testing on the Dell. Open `Restore-2.4.command` to return to the previous helper.

## Vostro All-in-one Installer v2.4

[Türkçe kurulum kılavuzu](README.tr.md)

[Download v2.4 and the SHA-256 checksum](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.4) · [Installer sources](v2.4/)

### Fixes confirmed on the owner’s Vostro

- **Black screen before the desktop** — the V12-Dell framebuffer configuration now matches Intel device 4628. The internal NCP005F panel reaches the Sequoia desktop.
- **Bluetooth pairing** — the RTL8821C firmware loader was adapted for USB 0BDA:C829. The owner confirmed devices can connect.
- **Internal speakers** — the XeSpeakers package permissions were corrected. The internal output now appears in Sound settings.
- **Full-screen video blackout** — the owner confirmed the DellPanel workaround stopped the screen going black when playback controls disappear. The helper adds a tiny click-through overlay while a full-screen window is active. It leaves GPU acceleration enabled.

### Install on Intel Sequoia

1. Download both release assets. In their folder run `shasum -a 256 -c Vostro-All-in-one-installer-v2.4.zip.sha256`. Extract the full ZIP after verification.
2. Keep a working USB EFI available. **Run either Install.command or Kur.command once. Each edits the internal OpenCore configuration.** It backs up the current plist in `EFI/OC/Vostro-HDMI-2.3/before`, pairs the graphics and audio devices using `hda-gfx`, and installs a per-user HDMI audio helper. Restart with the TV connected. Use `Restore-HDMI.command` to remove this helper and restore the matching previous configuration.
3. DellPanel starts automatically. To remove it run `bash Fullscreen.command remove` in the package folder.

### HDMI and Android TV — experimental

| File | What it does |
| --- | --- |
| HDMI-Detect.command | Requests a fresh display probe from Intel framebuffers and saves a report. |
| HDMI-Status.command | Reports external screens, HDMI audio availability and driver information on the Desktop. |
| HDMI-1080p.command | Requests 1920×1080 at 59.94 or 60 Hz on a single active extended display if advertised. |
| TV-Cast.command | Looks for Google Cast and AirPlay announcements for eight seconds, then exits. |

The audio helper selects a single available HDMI output. A working video link and a CoreAudio HDMI device still depend on the driver. **Picture, sound and hot-plug on this laptop await hardware confirmation.** For Chrome, allow Local Network access and grant Screen & System Audio Recording for desktop casting. macOS Screen Mirroring requires an AirPlay receiver. [Google Cast troubleshooting](https://support.google.com/chromecast/answer/3249268) · [Apple AirPlay help](https://support.apple.com/en-us/102587)

### Vostro Services

Both installers include DellPanel, the watchdog, Wi-Fi recovery, Bluetooth audio and Attesor. TV discovery is optional and never blocks installation. Only the separate legacy `Vostro-Services.command` disables automatic updates and offers the ARM cache download.

### Included services

| Component | Purpose |
| --- | --- |
| Service watchdog | Restarts missing coreaudiod and bluetoothd services |
| Wi-Fi recovery | Attempts to restore connectivity by cycling Wi-Fi after repeated failed probes |
| Bluetooth audio helper | Reapplies the existing output volume on detected Bluetooth playback transitions |
| OTA preferences | Disables automatic macOS update checks, downloads and installation preferences |
| Attesor headless | Experimental ARM64 app translation using prebuilt Intel binaries |

### ARM64 applications

The legacy services installer offers to download the Apple ARM64 shared cache (several GB). Internet access and sufficient disk space are required. Enter the path to a trusted ARM64-only app when prompted; the installer creates a separate wrapped copy in `~/Applications/Vostro ARM64`. Open that copy in Finder. Original apps are preserved. Universal apps do not need this step. Arbitrary unwrapped ARM64 apps are not intercepted automatically. GPU translation is disabled by default for this laptop; compatibility is not guaranteed.

### Troubleshooting and removal

Check system services with `sudo launchctl print system/com.emirex.dell-vostro3520.service-watchdog` and `sudo launchctl print system/com.emirex.vostro.wifi-recovery`. Check the audio agent with `launchctl print gui/$(id -u)/com.emirex.vostro.bluetooth-audio`.

From the extracted package, use `sudo bash service-helper/wifi-recovery.sh uninstall`, `bash service-helper/audio-install.sh uninstall` or `sudo bash service-helper/ota-preferences.sh enable` to remove the corresponding helper or restore recorded update preferences. Manual macOS updates remain possible; critical security/system data updates are not intentionally disabled.

**Experimental:** successful CI builds do not establish hardware stability. Wi-Fi recovery can briefly interrupt connections; Bluetooth silence during continuous playback may not be detected. If no Vostro Services prerelease is visible yet, wait for a successful [Actions build](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/actions). Do not substitute an older incomplete artifact.

---

## About this project

The Dell Vostro 3520 is a challenging platform for Hackintosh development, particularly because its 12th-generation Intel integrated graphics are not natively supported by macOS.

After extensive configuration, hardware-specific patches and testing, I successfully brought macOS Sequoia to my laptop with the internal display working on my setup. This repository documents the configuration, component fingerprints and hardware-specific changes behind that result.

This is not a generic Alder Lake EFI. It is tailored to the hardware configuration listed below.

## Hardware specifications

| Component | Specification |
| :--- | :--- |
| Laptop | Dell Vostro 3520 |
| Processor | Intel Core i5-1235U (12th Gen Alder Lake) |
| Integrated graphics | Intel UHD Graphics — `8086:4628` |
| Internal display | NCP005F |
| Bluetooth | Realtek — `0BDA:C829` |
| Audio controller | Cirrus Logic CS8409 — `1013:8409` |
| Operating system | macOS Sequoia 15 |
| Bootloader | OpenCore |
| SMBIOS | MacBookPro16,2 |

## What's working

These results apply to the owner’s laptop. External display and casting support are being tested.

| Feature | Status |
| :--- | :--- |
| macOS Sequoia boot and desktop | ✅ Working |
| Intel integrated graphics and internal display | ✅ Working |
| Display brightness controls | ✅ Working |
| Internal speakers and audio | ✅ Working |
| Microphone | ✅ Working |
| Wi-Fi | ⚠️ Intermittent dropouts |
| Bluetooth | ⚠️ Initial pairing works. Long sessions can end in disconnects and failed reconnection |
| Ethernet | ✅ Working |
| Keyboard and touchpad | ✅ Working |
| USB connectivity | ✅ Working |
| Battery status and power management | ✅ Working |
| Sleep and wake | ✅ Working |
| Internal storage | ✅ Working |
| Full-screen video | ⚠️ Browser playback works. Games and iPhone mirroring can black out |
| HDMI picture and audio | ⚠️ Picture works when connected before boot. Hot-plug, internal display recovery and HDMI audio remain unresolved |
| Google Cast and AirPlay | ⚠️ Discovery tool included. Streaming awaits retest |

> [!NOTE]
> The compatibility table reflects the owner's report for their own machine, not an independent certification or a guarantee for every Vostro 3520 configuration. GPU acceleration benchmarks, individual port tests and other hardware variants have not been independently verified.

## Technical highlights

- **Graphics:** WhateverXe V12-Dell and OpenCore kernel patches for the Intel `4628` framebuffer.
- **Audio:** CS8409HDA with the XeSpeakers HAL for the internal speakers.
- **Bluetooth:** Custom RTL8821C firmware patch for USB `0BDA:C829`, with the internal USB port mapped as `HS10` (`UsbConnector=255`) by `UTBMap.kext`.
- **Input and power:** Voodoo input drivers, VirtualSMC and Dell-specific sensor support.
- **Reproducibility:** SHA-256 verification of the required EFI components.

## Repository structure

```text
.
├── EFI/
│   └── OC/
│       ├── Kexts/
│       │   └── UTBMap.kext/
│       │       └── Contents/Info.plist
│       └── config.plist
├── service-watchdog/
│   ├── watchdog.sh
│   ├── install.sh
│   ├── uninstall.sh
│   └── com.emirex.dell-vostro3520.service-watchdog.plist
├── efi_creator.py
├── prepare-efi.py
├── files.json
├── tests/
│   └── test_efi_creator.py
├── bluetooth-changes.patch
├── bluetooth-revision.txt
├── .github/
│   └── workflows/
│       ├── main.yml
│       └── release-manker.yml
└── README.md
```

The repository provides a sanitized OpenCore configuration, a verified-file manifest and an EFI Creator. Third-party EFI binaries are not bundled; provide a matching source EFI and obtain binary components from sources you are authorized to use.

## EFI Creator

The public EFI Creator builds a new EFI using this project's sanitized OpenCore configuration,
model-specific USB map, and a source EFI containing the exact binary payloads listed in
[files.json]. All manifest-listed files are SHA-256 checked before they are copied, including
the SSDTs, OpenCore drivers and kext payloads. The source config.plist is never copied: the
creator uses the sanitized repository config, so the author's SMBIOS identifiers and backup
configs are not propagated.

**Important distribution note:** this repository does not bundle third-party EFI binaries.
You must provide a matching source EFI folder or ZIP whose files match files.json. This keeps
upstream binary licensing and redistribution terms intact. The creator cannot produce a complete
bootable EFI from the repository alone until a separately licensed template bundle is published.

### Build your own EFI

Requirements: Python 3.10+, Git, Make and a C compiler. If macserial is not already installed,
the creator builds the official OpenCorePkg 1.0.8 macserial utility automatically.

```bash
python3 efi_creator.py /path/to/EFI.zip ~/Desktop/Vostro3520-Generated/EFI
```

You can also pass an extracted EFI folder instead of a ZIP:

```bash
python3 efi_creator.py /path/to/source/EFI ~/Desktop/Vostro3520-Generated/EFI
```

The output directory must not already exist. The creator:

- Copies the manifest-listed OpenCore files, SSDTs, kexts and drivers.
- Uses this repository's sanitized config.plist and Vostro 3520 UTBMap.kext.
- Generates a fresh SystemSerialNumber and matching MLB with OpenCorePkg macserial.
- Generates a fresh SystemUUID and six-byte ROM.
- Refuses mismatched source files and refuses to overwrite an existing output.

The SMBIOS product remains MacBookPro16,2, as configured for this EFI. These are generated
identifiers, not Apple-issued hardware serials; uniqueness against every existing Apple device
cannot be guaranteed. The ROM is random rather than the laptop's physical NIC MAC, so Apple
iMessage/FaceTime services are not guaranteed. Keep each generated EFI private and do not share
its SMBIOS values.

prepare-efi.py remains as a compatibility entry point and runs the same creator.
## Bluetooth connection stability

The RTL8821C Bluetooth radio is a separate internal USB device (`0BDA:C829`). This repository
uses a model-specific `UTBMap.kext` for Intel XHCI `8086:51ED`, marking `HS10` as internal
(`UsbConnector=255`). The HS10 assignment is adapted from the public
[xiefnity/Vostro-3520-Hackintosh USB map](https://github.com/xiefnity/Vostro-3520-Hackintosh).

The installer is now a **standalone script**: it does not need a repository checkout, a manually
mounted `GBOS` volume, or a supplied disk path. It identifies the APFS physical store used by the
currently running macOS system, finds the unique EFI partition on that same physical disk, mounts
it if needed, and verifies that it contains this Vostro's OpenCore layout and expected kexts. It
also checks for the Realtek USB device `0BDA:C829`. If the system EFI cannot be identified
unambiguously, or the expected hardware/configuration is absent, it exits without modifying any
EFI. It does not search or write to unrelated external EFI volumes.

Run the copied script on the target Dell Vostro 3520:

```bash
sudo bash install-bluetooth-usb-map.sh
```

Before the first change, the installer makes and verifies a **complete copy of the original EFI**
under `/Users/Shared/Dell-Vostro-3520-EFI-Backup-<timestamp>/EFI` on the running macOS volume.
Only after that verification does it replace the USB map and update the Bluetooth NVRAM values
in `config.plist`. The backup is kept even after a successful installation.

The OpenCore NVRAM configuration sets these controller-selection defaults:

- `bluetoothInternalControllerInfo`: 14 zero bytes.
- `bluetoothExternalDongleFailed`: one zero byte.
- `bluetoothHostControllerSwitchBehavior`: `always`.
- `-btlfxboardid` remains in `boot-args`.

Restart macOS after applying the change. This is an EFI-level repair; the separate service watchdog
only restarts the `bluetoothd` process and cannot repair a failed USB controller or firmware upload.

If Bluetooth drops out again, collect evidence before attempting another restart:
run `sudo bash collect-bluetooth-diagnostics.sh` from the `service-watchdog/` folder.
The read-only collector gathers the last 7 days of Bluetooth/USB/launchd logs and current
hardware/service state into a ZIP under `/Users/Shared`. See
[service-watchdog/README.md](service-watchdog/README.md#collect-diagnostics-before-changing-anything).

## Automatic audio and Bluetooth service recovery

The optional `service-watchdog/` package restores only the two services used by this laptop's audio and Bluetooth stacks:

- **Audio:** `com.apple.audio.coreaudiod` / `coreaudiod` (CS8409HDA and the XeSpeakers HAL are used by the audio stack).
- **Bluetooth:** `com.apple.bluetoothd` / `bluetoothd` (the Dell RTL8821C firmware kext remains managed by OpenCore).

The watchdog runs as a macOS LaunchDaemon, checks every 30 seconds, and re-enables, bootstraps or starts a service only when that specific service is missing or its process is stopped. It does not restart macOS, Wi-Fi, VPN, networking, or other processes.

Install it on the running macOS system:

```bash
cd service-watchdog
sudo ./install.sh
```

If the EFI volume is mounted at `/Volumes/GBOS` and contains `EFI/OC`, the installer also saves a copy under `/Volumes/GBOS/ServiceWatchdog`. It does **not** modify `EFI/OC/config.plist` or OpenCore files: macOS LaunchDaemons run after macOS boots and cannot be executed by UEFI/OpenCore itself. See [service-watchdog/README.md](service-watchdog/README.md) for verification and removal instructions.

## Windows gaming without CrossOver

<div align="center">

### Don't pay for CrossOver!

**Manker Wine Intel v2.5**

Play compatible Windows games on your Dell Vostro 3520 Hackintosh using a free Wine-based compatibility layer.

[![Download Manker](https://img.shields.io/badge/Download-Manker_Wine_Intel-2EA44F?style=for-the-badge&logo=github)](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/manker-wine-intel-v2.5)

</div>

| Feature | Availability |
| :--- | :--- |
| Native Intel x86_64 application | ✅ |
| macOS Sequoia 15 build | ✅ |
| Free Wine runtime support | ✅ |
| Paid CrossOver requirement | None |
| Rosetta 2 requirement | None |
| Game library and Steam integration | ✅ |
| Official Anker Launcher companion in Wine (experimental) | ✅ |
| GitHub Actions build and automated tests | ✅ |

Install a compatible Intel macOS Wine distribution (such as Wine Staging) from [macOS Wine builds](https://github.com/Gcenx/macOS_Wine_builds/releases). Download Manker from Releases, extract the ZIP, move the app to Applications, and configure a Wine prefix.

Manker is an experimental port of [ltomo2's Manker](https://github.com/ltomo2/Manker---AnkerGames-for-Mac). Wine is installed separately. Actual gameplay and GPU performance depend on the system and the individual game; they have not been independently verified. Games are not included. The app is ad-hoc signed, not Apple-notarized.

The **AnkerGames launcher** panel downloads only the official Windows Anker Launcher installer from ankergames.net, verifies its SHA-256 against the official page, and attempts to run it in the selected Wine prefix. AnkerGames officially supports Windows and Linux, not macOS, so this Wine route is experimental. The official launcher performs its own eight-character device-code sign-in; Manker never asks for or stores your password, cookies or device token. Set the official launcher's game folder to `C:\\Games` inside the Manker prefix. After a game finishes downloading and extracting in the official app, use **Refresh library** in Manker. Manker does not reproduce AnkerGames' private download API.

**Graphics note:** WhateverXe is the macOS-side Intel iGPU acceleration layer; it is not a Wine DirectX renderer. Manker leaves the EFI and macOS graphics kexts untouched and uses WineD3D as its conservative Windows-game translation backend. The Intel preset starts at 1280×720 / 60 FPS; individual games may ignore or override launch-time quality settings. WhateverXe and its matching macOS Graphics package must already be installed and working before launching games.

## Components and credits

| Project | Reference / purpose |
| :--- | :--- |
| [OpenCore](https://github.com/acidanthera/OpenCorePkg) | Bootloader |
| [WhateverXe V12-Dell](https://github.com/pedrovrs301-gif/dell-inspiron-3520-i5-1235u-sequoia) | `v12-dell-sequoia-2026.11.18`; 4628 framebuffer fix via OpenCore Kernel/Patch |
| [RealtekBluetoothFirmware-RTL8821C](https://github.com/Yangcheng811/RealtekBluetoothFirmware-RTL8821C) | Custom Bluetooth firmware |
| [USBToolBox](https://github.com/USBToolBox/kext) | USB port-map loader |
| [Vostro-3520-Hackintosh](https://github.com/xiefnity/Vostro-3520-Hackintosh) | Reference HS10 internal-port assignment for Realtek `0BDA:C829` |
| [VostroXe](https://github.com/henriquejsza/VostroXe) | Audio and graphics-related system components; revision `0be35551395f9cd331ccda90020adf7459c4a4dd` |
| [Manker](https://github.com/ltomo2/Manker---AnkerGames-for-Mac) | Original Windows game library |
| [Wine](https://www.winehq.org/) | Windows compatibility layer |

For Bluetooth, check out the revision in [bluetooth-revision.txt](bluetooth-revision.txt), apply [bluetooth-changes.patch](bluetooth-changes.patch), and run `bash build.sh`. Place the resulting kext as `RTL8821C-Dell.kext`. Different compilers may produce different hashes.

Internal speakers require the XeSpeakers HAL inside macOS in addition to CS8409HDA.kext. WhateverXe Graphics must also be installed separately on the system.

Obtain IO80211FamilyLegacy, IOSkywalkFamily and other system components from sources you are authorized to use. The manifest records fingerprints of the versions that worked on GBOS.

Credit belongs to the developers and maintainers of all upstream projects. Third-party software remains subject to its respective licensing terms.

---

<div align="center">

**Built with persistence. Powered by OpenCore.**

If this project helps you, consider giving the repository a star.

</div>
