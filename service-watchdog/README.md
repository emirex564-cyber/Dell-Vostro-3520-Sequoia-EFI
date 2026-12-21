# Dell Vostro 3520 — Audio & Bluetooth Service Watchdog

> **EN** · For a fresh installation, download and install macOS Sequoia first. Verify that it boots, keep a bootable USB and an EFI backup, then upgrade to macOS Tahoe 26.7.4. If you already run Tahoe, skip the Sequoia step.
>
> **TR** · Yeni kurulumda önce macOS Sequoia’yı indirip kurun. Açılışı doğrulayın, çalışan bir USB ve EFI yedeği hazırlayın ve ardından macOS Tahoe 26.7.4’e yükseltin. Zaten Tahoe kullanıyorsanız Sequoia adımını atlayın.

This package installs a small macOS LaunchDaemon that checks **only** these two Apple services every 30 seconds:

- `com.apple.audio.coreaudiod` — CoreAudio (`coreaudiod`)
- `com.apple.bluetoothd` — Bluetooth (`bluetoothd`)

If either service is disabled, unloaded, or its process is absent, the watchdog re-enables/loads and starts that specific service. It does not reboot macOS, touch Wi-Fi/VPN/network services, reload kexts, or restart unrelated processes. This is only a launchd-process watchdog: it cannot repair a Realtek USB controller, correct a USB port map, or reload Bluetooth firmware after a controller-level failure. For the Vostro 3520 RTL8821C USB-map repair, see the repository README section “Bluetooth connection stability”.

## Install

From this directory on the Hackintosh:

```bash
sudo ./install.sh
```

The installer registers the watchdog at `/Library/LaunchDaemons` and installs its script under `/usr/local/libexec`. If `/Volumes/GBOS` is mounted and contains `EFI/OC`, it also copies this package to `/Volumes/GBOS/ServiceWatchdog` as a backup. **It does not edit `EFI/OC/config.plist` or any OpenCore files.**

The LaunchDaemon starts at boot and checks every 30 seconds. Because the request is to restore CoreAudio whenever it is absent, this also starts `coreaudiod` again if macOS had allowed it to idle-exit; that trades a small amount of background activity for continuous availability.

## Collect diagnostics before changing anything

If Bluetooth disappears again, run the read-only collector **before** toggling Bluetooth,
restarting `bluetoothd`, sleeping/waking, or rebooting:

```bash
sudo bash collect-bluetooth-diagnostics.sh
```

It collects the last 7 days of Bluetooth/USB/XHCI/launchd unified logs, the current
`bluetoothd` and watchdog launchd state, USB/IORegistry and Bluetooth hardware reports,
loaded Bluetooth/USB kexts, relevant NVRAM keys, and recent related crash reports.
It creates a ZIP in `/Users/Shared`.

The collector does not modify EFI, NVRAM, kexts or launchd state and does not restart any
service. Common serials, MAC addresses and user paths are redacted; paired Bluetooth device
names may remain in the system-profiler report, so review it before sharing.

## Verify

```bash
sudo launchctl print system/com.emirex.dell-vostro3520.service-watchdog
pgrep -x coreaudiod
pgrep -x bluetoothd
```

Recovery events are written to the macOS unified/system log with the tag `DellVostro3520ServiceWatchdog`:

```bash
log show --last 1h --style compact --predicate 'eventMessage CONTAINS "Started stopped service" OR eventMessage CONTAINS "Re-enabled disabled service" OR eventMessage CONTAINS "Bootstrapped missing service"'
```

## Uninstall

```bash
sudo ./uninstall.sh
```

This removes only this project's LaunchDaemon and script. The optional backup folder on the EFI volume is deliberately left in place. The watchdog requires macOS to be booted; OpenCore/UEFI itself cannot run macOS LaunchDaemons.
