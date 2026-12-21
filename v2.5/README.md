# Vostro 3520 v2.5 · experimental Intel Sequoia update

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.
>
> **Legacy Sequoia package** · For Tahoe use [v2.9](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9). **Eski Sequoia paketi** · Tahoe için v2.9’u kullanın.

Use the complete installer ZIP. Keep an independently bootable USB EFI and a copy of your working EFI. Run Install.command or Kur.command once on the Dell desktop without sudo. Restart. A kernel driver regression could prevent startup. The repository source folder alone lacks the packaged binaries.

The installer verifies the expected Realtek and WhateverXe binaries. It backs up config.plist and both Realtek bundles in EFI/OC/Vostro-2.5 and installs the new versions. It preserves your SMBIOS. It removes the optional WhateverXe -wex-edp-blank flag and keeps -wex-edp-keep. Check panel sleep and battery use. It leaves the WhateverXe binary intact. DellPanel now expands its faint overlay after pointer inactivity. Direct scanout may still bypass it.

Connect one TV in extended mode. The helper tries to make the detected wired display primary for the session and route a single live HDMI/DisplayPort output. It does not force a closed laptop to stay awake. Press Control + Option + Command + H to request another display probe and prefer the internal screen when available. This also works without a visible desktop if the session is awake. No new HDMI codec is provided. DVI-only output, missing driver events and inactive displays may require a restart.

Wi-Fi now respects the card's Bluetooth coexistence setting. The old automatic Wi-Fi cycling service is uninstalled. The Bluetooth loader retries one early controller read on timeout or not-ready, then hands off to macOS. It cannot repair a later USB disconnect. Run Report.command at failure and before restarting. Recover-Bluetooth.command requests a one-time Bluetooth service restart, disconnecting accessories. macOS may refuse. No pairing records are erased.

The bundled install includes the existing service watchdog, Bluetooth audio helper and Attesor. It leaves update preferences alone. The optional legacy Vostro-Services.command disables automatic updates. Restore-EFI.command restores the matching backup, removes the display routing helper and reinstalls DellPanel 2.4.1. It does not undo other services. If startup fails, boot the known-good USB EFI. With the internal EFI mounted, restore config.plist and the two Kexts subfolders from EFI/OC/Vostro-2.5 to their corresponding locations under EFI/OC. Do not overwrite unrelated files.

EFI Creator accepts --drivers /path/to/extracted/v2.5/drivers with the normal matching EFI source. The stock radio profile remains available without this option. An EFI built with the new drivers has no installer rollback until you make your own backup.

Source changes dated 2026-12-16. RTL88WiFi 8cebe79209d05e8760e17603af6a344941920381 (X1REN41L) and RealtekBluetoothFirmware-RTL8821C 1ba52aed3c0b9bb6dd2458c411c6128aa534c3f9 (Yangcheng811) are GPLv2. The complete installer includes Realtek-sources.tar.gz with modified sources and notices. Build with make rtl88wifi in wifi/driver/RTL88WiFi and bash build.sh in bluetooth. Rebuilt hashes may differ. For the repository patches apply bluetooth-changes.patch before bt.patch. Hardware results for this update remain unverified.
