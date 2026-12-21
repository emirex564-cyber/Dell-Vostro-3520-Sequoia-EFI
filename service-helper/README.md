## macOS service helpers (experimental)

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.

No EFI, NVRAM or kext changes. From this directory run `sudo bash wifi-recovery.sh install` and `bash audio-install.sh install` (audio requires Xcode Command Line Tools). Uninstall with the same commands replacing install with uninstall. Disable any earlier Wi-Fi watchdog before installing. Wi-Fi checks every 20 seconds, cycles after three failed HTTPS probes, with a 180-second cooldown. It skips manually disabled Wi-Fi and other default routes; association detection may fail on Sequoia and upstream outages can trigger recovery. Audio polls Bluetooth default output stream activity and reapplies existing volume on stream start; it does not detect actual silence or guarantee recovery when stream activity never changes. No hardware or macOS compilation tests performed. Both are opt-in workarounds.
