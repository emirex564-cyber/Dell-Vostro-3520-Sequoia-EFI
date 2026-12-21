# Vostro All-in-One Installer 2.8 · Intel Dell Vostro 3520

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.

1. Extract the full release ZIP. The EFI-Creator folder includes the sanitized EFI template. From that folder run `python3 efi_creator.py /path/to/matching/EFI ~/Desktop/Vostro28/EFI`. Supply a matching V12-Dell source EFI. Python 3.10+, Git, Make and a compiler are needed unless a compatible macserial is supplied with Python. Never share generated identifiers.
2. On an existing supported internal V12-Dell OpenCore installation, run Install.command or Kur.command once without sudo. It verifies the graphics binary and updates the internal config.plist, preserving your identifiers. It does not copy the template over your own configuration. Restart from the updated EFI. This is not a fresh bootloader installer.
3. The profile includes five 4628 framebuffer patches, three cursor patches, and Darwin 25 limits for WhateverXe V12-Dell, RTL88WiFi and CS8409HDA. The installer keeps the existing radio binaries and Bluetooth version limits. No HDMI routing. Do not mix this profile with WhateverXe 0.9.0. Matching macOS graphics components must already be installed.
4. DellPanel, XeSpeakers, service watchdog, Bluetooth audio helper and Attesor are included. Automatic Wi-Fi cycling is removed. If the speaker is missing, restart and run Install-Audio.command. Report.command saves local diagnostics. The optional TV-Cast.command checks wireless discovery.
5. Restore-EFI.command restores only the matching config backup. If startup fails, use the backup USB and copy EFI/OC/Vostro-2.8/before to EFI/OC/config.plist on the internal disk. User services and audio are separate.

Experimental. Tested on EFI copies. Actual graphics acceleration, audio, Wi-Fi and Bluetooth on Tahoe 26.7.4 require device testing. The package excludes personal identifiers and third-party EFI binaries.
