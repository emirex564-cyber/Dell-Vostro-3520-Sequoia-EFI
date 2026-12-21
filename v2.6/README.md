# Vostro 3520 v2.6 · Internal display

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.

On the Dell, keep a bootable USB EFI and run **Remove-HDMI.command** without sudo, then restart. It unloads the old routing agent for this login and removes its files. It checks the internal OpenCore EFI and removes matching onboard-1 data from the graphics and audio paths, preserving pre-existing keys recorded in the v2.3 backup. If changed, the original plist is kept in EFI/OC/Vostro-2.6-backup.XXXXXX (random suffix). To undo the EFI edit, restore that config.plist to EFI/OC before any further EFI changes.

**Install.command** and **Kur.command** also reinstall DellPanel. Use only one. Wireless casting remains separate. No kext, radio, internal speaker or OS update settings are replaced. This update removes the project's HDMI handling. The physical port may still work through macOS. Do not run the older installers afterwards.

Intel Tahoe 26 and Sequoia 15 are accepted. The owner reports Tahoe 26.7.4. Exact-build compatibility and boot on the Dell have not been independently tested.
