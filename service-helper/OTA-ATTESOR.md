# Dell Vostro 3520 macOS Sequoia: Optional OTA controls and ARM64 experiment

## OTA macOS auto-update preferences (reversible)

Run in the `service-helper` directory:

```bash
sudo bash ota-preferences.sh status
sudo bash ota-preferences.sh disable
# Restore your exact prior preferences:
sudo bash ota-preferences.sh enable
```

This helper modifies **automatic Software Update preferences only** in `/Library/Preferences/com.apple.SoftwareUpdate`. It makes a one-time per-key backup in `/var/db/com.emirex.vostro.softwareupdate-backup.plist` before disabling automatic macOS checks, downloads and installation. Manual macOS updates remain available. It does **not** stop `softwareupdated`, install profiles, change SIP/SSV, block Apple servers or modify EFI. `ConfigDataInstall` and `CriticalUpdateInstall` remain unchanged intentionally so security and system-data fixes can continue. Check **System Settings → General → Software Update → Automatic Updates** to confirm the current effective settings; macOS version/management policies may override defaults. This is **not an absolute block** against all OTA updates. Disabling updates reduces security unless you keep up with manual patching.

## ARM64-only macOS applications via Attesor: EXPERIMENTAL

Upstream: https://github.com/TheNightlyGod/Attesor (MIT, see upstream LICENSE and NOTICE).

The Intel x86_64 Dell Vostro 3520 / Sequoia EFI **cannot natively execute arm64 or arm64e Mach-O apps**. Apple's Rosetta 2 handles Intel apps on Apple Silicon, not the reverse. Attesor claims an experimental user-space **reverse-Rosetta** engine with ARM64 code translation, a launcher shim, Apple Silicon dyld/shared cache loading, and a Metal bridge. These are **upstream claims**, not verified on this laptop, and not a capability provided by this EFI. In particular, the Vostro's unsupported Alder Lake Intel UHD graphics use unofficial framebuffer patches; reliable Metal acceleration and all ARM64 apps are not guaranteed.

The local helper does NOT add Attesor to the EFI, and does NOT bypass kernel, driver, code-signing or architecture restrictions. It has zero system changes in check mode.

```bash
bash attesor-helper.sh check
bash attesor-helper.sh build
# Review upstream manager/build_app.sh and then run manually:
cd ~/Developer/Attesor
bash manager/build_app.sh
```

The helper clones the exact upstream source to `~/Developer/Attesor` only if that directory is empty; it does not execute fetched scripts automatically or download Apple files. Follow Attesor's own GUI onboarding and check applicable software license terms before downloading Apple's arm64 cache. Attesor uses userland emulation and may be incomplete, slow or unstable. Xcode Command Line Tools, Rust/cargo and upstream build dependencies are needed.

## Testing

Static review only; no Dell Vostro 3520 Sequoia hardware run, no ARM64 application launch, and no guarantee that `Attesor.app` builds. Never overwrite your working EFI for either feature.
