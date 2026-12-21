# Vostro All-in-one Installer v2.4

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.
>
> **Legacy Sequoia package** · For Tahoe use [v2.9](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9). **Eski Sequoia paketi** · Tahoe için v2.9’u kullanın.

[Türkçe kurulum kılavuzu](README.tr.md)

[Download v2.4 and the SHA-256 checksum](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.4)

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