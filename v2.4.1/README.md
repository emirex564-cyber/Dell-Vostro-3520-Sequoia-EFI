# DellPanel 2.4.1 · Intel macOS Sequoia

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.
>
> **Legacy Sequoia package** · For Tahoe use [v2.9](https://github.com/emirex564-cyber/Dell-Vostro-3520-Sequoia-EFI/releases/tag/v2.9). **Eski Sequoia paketi** · Tahoe için v2.9’u kullanın.

Quit games, extract the ZIP and open Install.command as your normal user. Reopen the game. This replaces only the DellPanel login agent. It does not change EFI, drivers or GPU acceleration. Install after the v2.4 bundle, which otherwise replaces this update.

A faint, click-through 3 × 3 point marker stays on the awake internal display across apps and Spaces, including the desktop. It may increase battery use. Exclusive display capture can bypass overlays. If full screen still blacks out, use a borderless window at desktop resolution. Test full screen for 30 seconds without moving the mouse, switch Spaces and return.

Open Restore-2.4.command for the previous browser workaround. To remove DellPanel entirely, run `bash Install.command remove` from this folder. To verify without installing, run `bash Install.command check`.
