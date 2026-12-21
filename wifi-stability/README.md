# Optional Dell Vostro 3520 Wi-Fi stability recovery

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.

The Realtek `RTL88WiFi.kext` can remain associated while network traffic stops after long uptime. This optional macOS LaunchDaemon supplies a **workaround**, not a permanent driver or firmware repair. The EFI Wi-Fi binary is deliberately left unchanged.

Install (on the running Sequoia system):

```bash
sudo bash wifi-watchdog.sh --install
```

Uninstall:

```bash
sudo bash wifi-watchdog.sh --uninstall
```

The monitor runs every 120 seconds. It only toggles Wi-Fi after three consecutive failed probes, while Wi-Fi is on, has an IPv4 address and is the default route; it then enforces a 30-minute cooldown. It checks the local gateway, a public IP, and Apple's HTTPS connectivity page. Any successful check clears the streak. It does not touch Wi-Fi when Ethernet or a VPN is the default route. It does not reload kexts or change Bluetooth or DNS configuration.

**Limitations:** captive portals, IPv6-only networks, ICMP blocking combined with HTTPS blocking, and unusual routing configurations may cause missed or false diagnoses. Resetting Wi-Fi can interrupt active sessions and may briefly affect the combo Bluetooth radio. A kernel driver deadlock may not respond to a radio power cycle. Do not enable until you are comfortable with this behavior.

Run `bash -n wifi-watchdog.sh` for a static syntax check. Actual recovery requires testing on the Vostro. Back up your EFI before changing boot configuration.

For Bluetooth, the repository template already includes `UTBMap.kext` with internal `HS10` port and the Dell-specific RTL8821C firmware, while a previously uploaded EFI may not yet have these settings. The uploaded EFI needs its own separately installed ZIP; simply merging this PR does not change a machine's EFI partition.
