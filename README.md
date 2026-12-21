<div align="center">

# Dell Vostro 3520 — macOS Tahoe

### They said it was impossible. I made it possible.

**12th Gen Intel · Alder Lake · OpenCore · macOS 26**

![macOS](https://img.shields.io/badge/macOS-Tahoe_26-000000?style=for-the-badge&logo=apple&logoColor=white)
![Intel](https://img.shields.io/badge/Intel-Core_i5--1235U-0071C5?style=for-the-badge&logo=intel&logoColor=white)
![OpenCore](https://img.shields.io/badge/Bootloader-OpenCore-24292F?style=for-the-badge)
![Status](https://img.shields.io/badge/Vostro_v2.8-Internal_display-DA9325?style=for-the-badge)

**OpenCore for the Dell Vostro 3520 with Intel UHD 4628 graphics, Cirrus CS8409 audio and Realtek wireless hardware.**

[Hardware](#hardware-specifications) · [Compatibility](#whats-working) · [Installation](#efi-creator) · [Fixes and FAQ](#fixes-and-faq) · [Bluetooth stability](#bluetooth-connection-stability) · [Service recovery](#automatic-audio-and-bluetooth-service-recovery) · [Windows gaming](#windows-gaming-without-crossover) · [Downloads](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases)

</div>

---

## Vostro All-in-One Installer 2.8

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.

[Download the installer, EFI Creator and sanitized EFI template](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.8) · [English guide](v2.8/README.md) · [Türkçe](README.tr.md)

Use the V12-Dell graphics binary. The eight device-specific patches do not match stock WhateverXe 0.9.0. The EFI template keeps the USB profile’s Bluetooth limit unchanged and enables graphics, Wi-Fi and internal audio through Darwin 25. Back up your EFI before upgrading. Hardware verification on Tahoe is pending.

### Fixes confirmed on the owner’s Vostro

- **Black screen before the desktop** — the V12-Dell framebuffer configuration now matches Intel device 4628. The internal NCP005F panel reaches the Sequoia desktop.
- **Bluetooth pairing** — the RTL8821C firmware loader was adapted for USB 0BDA:C829. The owner confirmed devices can connect.
- **Internal speakers** — the XeSpeakers package permissions were corrected. The internal output now appears in Sound settings.
- **Full-screen video blackout** — the owner confirmed the DellPanel workaround stopped the screen going black when playback controls disappear. The helper adds a tiny click-through overlay while a full-screen window is active. It leaves GPU acceleration enabled.

### Legacy Sequoia services

The following notes describe the older packages. See the v2.8 guide for the current service selection.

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

## Fixes and FAQ

The reports below apply to this repository's Dell Vostro 3520 configuration. The owner confirmed several fixes on Sequoia. Tahoe hardware results vary by component and some still need retesting.

### Which installer should I use on Tahoe?

Use the [All-in-One Installer 2.9 release](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9) for the v2.8 EFI profile, EFI Creator, bundled services and RAM Auto. For a fresh install, install Sequoia, verify it starts, then update to Tahoe 26.7.4. If Tahoe already starts, skip the Sequoia step. Keep a working USB EFI and a separate backup. On an existing supported internal V12-Dell OpenCore installation, extract the full archive and run either `Install.command` or `Kur.command` without sudo. Both perform the same installation. See [EFI Creator](#efi-creator) for preparing a new EFI from a matching source.

### The internal screen is black or the cursor glitches

Use the matching WhateverXe V12-Dell binary and the five Intel `4628` framebuffer patches and three cursor patches from the Tahoe profile. Stock WhateverXe 0.9.0 is incompatible with these patches. The owner confirmed the internal panel reaches the Sequoia desktop. If the updated internal EFI fails to boot, start from the working USB and follow the [EFI restore instructions](v2.8/README.md).

### The screen goes black in full screen, after sleep or when unplugging HDMI

The bundled DellPanel helper addressed the blackout when browser playback controls disappeared on the owner's laptop. [DellPanel 2.4.1](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.4.1) is also available as a standalone workaround. Full-screen games and iPhone mirroring can still black out. Long sleep and display hand-off after HDMI unplugging need separate testing.

### Internal audio is missing or Bluetooth and Wi-Fi drop out

- **Speakers:** Restart after installation. If the output is still missing, run the bundled `Install-Audio.command` to apply the XeSpeakers setup for CS8409HDA. See [service recovery](#automatic-audio-and-bluetooth-service-recovery) for stopped audio and Bluetooth services.
- **Bluetooth:** Initial pairing was confirmed, but some sessions fail to reconnect. Use the [HS10 USB map and diagnostics instructions](#bluetooth-connection-stability) for the matching Realtek `0BDA:C829` hardware. The separate [RTL8821C firmware release](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/434343) is experimental. The Tahoe installer preserves its Bluetooth firmware and version limit.
- **Wi-Fi:** Use the matching RTL88WiFi setup from the Tahoe profile. Connectivity under sustained use remains intermittent on some sessions. Automatic Wi-Fi cycling was removed from the current installer.

### Does HDMI audio, hot-plugging or Android TV mirroring work?

The owner reported HDMI video when connected before boot. HDMI audio, live hot-plugging and returning to the internal panel after unplugging remain unresolved. The current installer omits automatic HDMI routing. Use the bundled `TV-Cast.command` to check Google Cast and AirPlay discovery. Put both devices on the same local network. The macOS Screen Mirroring menu requires an AirPlay receiver. Seeing a receiver in discovery only confirms that it advertised its service.

### The laptop has 8 GB of RAM or runs hot

- **8 GB:** Install [RAM Auto 1.1](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9) with `Install-RAM.command`, or use All-in-One 2.9. It starts at login and may ask inactive Apple utilities without detected windows to quit under sustained memory pressure. Use `Status-RAM.command` to check or `Remove-RAM.command` to uninstall. [RAM 1.0](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/ram-v1.0) is available for manual selection. macOS manages swap automatically, and adding physical memory is required for 16 GB of RAM.
- **Heat:** [Cooling Profile 1.0](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/thermal-v1.0) enables Low Power Mode on battery and AC where macOS exposes both settings. The package can restore the prior values. Peak performance can drop. Temperature reduction and compatibility on the target Dell have yet to be verified.

### How do I capture a problem as it happens?

Download [System Logger 1.0](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/logs-v1.0) and connect a writable volume named `GBOS`. The two included commands collect available macOS logs from local midnight and record live errors and performance samples. Use `Vostro-Logs-Light.command` for fewer live messages. Reproduce the issue, note the time and press Control-C before ejecting. YouTube and media matches depend on what macOS logs. Browser developer-console events need a separate capture. Review excerpts before sharing since system logs can contain personal data.

### What about About This Mac or App Store sign-in?

The owner reported that About This Mac started working again. There is no verified standalone fix for it in the current release. An App Store message saying the Apple Account is locked should be checked through [Apple Account recovery](https://iforgot.apple.com/). The EFI and install packages have no verified fix for account lockouts.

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
| Operating system | macOS Tahoe 26.7.4 (owner report) |
| Bootloader | OpenCore |
| SMBIOS | MacBookPro16,2 |

## What's working

These results apply to the owner’s laptop. External display and casting support are being tested.

| Feature | Status |
| :--- | :--- |
| macOS Tahoe boot and desktop | Owner reports upgrade |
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
