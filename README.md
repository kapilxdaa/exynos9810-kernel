# ⚡ DS-ACK Exynos9810 Kernel

### A Custom Kernel for Samsung Galaxy S9 / S9+ / Note 9

<p align="center">
  <img src="https://img.shields.io/badge/Kernel-Linux%204.9.337-blue?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Android-16-green?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Root-KazeSU-purple?style=for-the-badge" />
  <img src="https://img.shields.io/badge/SUSFS-2.3.0-orange?style=for-the-badge" />
</p>

<p align="center">
  <b>Performance • Stability • Root • SUSFS</b>
</p>

---

## 📱 Supported Devices

| Device | Model | Codename |
|---|---|---|
| Samsung Galaxy S9 | SM-G960F | starlte |
| Samsung Galaxy S9+ | SM-G965F | star2lte |
| Samsung Galaxy Note 9 | SM-N960F | crownlte |

**Platform:** Samsung Exynos 9810 (Universal9810)

## 🔥 About

DS-ACK Exynos9810 Kernel is a custom Linux kernel based on the DS-ACK V1.16 source, developed for the Samsung Exynos 9810 device family.

This project brings together the KazeSU kernel-based root solution and SUSFS integration, with a focus on compatibility, stability and a clean kernel experience.

Designed for Android 16-based One UI environments, this kernel aims to extend the life and capabilities of the Galaxy S9, S9+ and Note 9.

## ⚙️ Kernel Information

| Component | Details |
|---|---|
| Kernel Version | Linux 4.9.337 |
| Kernel Base | DS-ACK V1.16 |
| Architecture | ARM64 |
| SoC | Samsung Exynos 9810 |
| Android Target | Android 16 |
| Root Solution | KazeSU v4.3.0 |
| SUSFS | v2.3.0 |
| Compiler | Google Clang 20.0.0 |
| Toolchain Revision | R547379 |
| SELinux | Enforcing |

## ✨ Features

- KazeSU kernel-based root integration.
- SUSFS v2.3.0 support.
- Multi-manager compatibility.
- SELinux Enforcing support.
- Android 16 / One UI compatibility target.
- Support for all three Exynos9810 device variants.
- Automatic device detection in the flashable installer.
- Device-specific kernel image packaging.
- Recovery flashable ZIP support.
- Google Clang 20 toolchain.
- Based on DS-ACK V1.16.

## 🛡️ Root Management

**KazeSU**

KazeSU provides kernel-based root access and an integrated management experience.

- KazeSU v4.3.0
- Kernel-level root implementation.
- Manager-based root management.
- Multi-manager support.

**Manager:** [KazeSU Official Releases](https://github.com/KazeSU/KazeSU/releases)

## 🧩 SUSFS Support

SUSFS v2.3.0 is integrated into the kernel.

SUSFS provides additional filesystem-related functionality for supported root environments.

**Version:** 2.3.0

## 📥 Installation

### Method 1 — Recovery ZIP

1. Download the ZIP matching your device.
2. Reboot into a compatible custom recovery.
3. Select the downloaded kernel ZIP.
4. Flash the package.
5. Reboot your device.
6. Install the official KazeSU Manager if required.

The installer automatically detects the supported device and selects the corresponding kernel image.

### Method 2 — Kernel Image

Advanced users can flash the device-specific `.img` file to the appropriate boot partition using a compatible flashing method.

**Important:** Always verify your device model before flashing.

## 📦 Downloads

Visit the repository's Releases section for available builds:

[GitHub Releases](https://github.com/kapilxdaa/exynos9810-kernel/releases)

Build packages are provided for supported devices.

## 🔍 Verify Installation

After booting, you can verify the kernel through ADB:

```bash
adb shell uname -r
```

Check the root version:

```bash
adb shell su -v
adb shell su -V
```

Check SUSFS messages:

```bash
adb shell su -c "dmesg | grep -i susfs"
```

## ⚠️ Disclaimer

- Flash at your own risk.
- This kernel is provided without any warranty.
- Always keep a backup of your important data and a known-working boot image.
- Use only the package intended for your device.
- The developer is not responsible for bootloops, data loss, bricked devices or other damage resulting from improper installation.
- Compatibility may vary depending on the ROM and firmware installed.

## 🙏 Credits & Acknowledgements

This project would not be possible without the work of the following developers and communities:

- **Duhan (@duhansysl)** — DS-ACK kernel development and upstream work.
- **AnanJaser1211** — Original Apollo kernel and build infrastructure.
- **KazeSU Contributors** — KazeSU root solution.
- **SUSFS Contributors** — SUSFS implementation and development.
- **Exynos9810 Community** — Device support, development and contributions.

### Source References

- [Duhan – Exynos9810 Kernel](https://github.com/duhansysl/exynos9810-kernel)
- [AnanJaser1211 – Apollo Kernel](https://github.com/ananjaser1211/Apollo)
- [KazeSU](https://github.com/KazeSU/KazeSU)

---

## ⭐ Support Development

If you find this project useful:

- Star ⭐ this repository.
- Report bugs through GitHub Issues.
- Share feedback and compatibility reports.
- Respect the original developers and their contributions.

<p align="center">
  <b>DS-ACK Exynos9810 Kernel</b><br/>
  Built for the Exynos9810 community.
</p>
