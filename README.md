<h1 align="center">⚡ New DS-ACK V1.16 Exynos9810 Kernel</h1>
 <p align="center"> <img src="https://img.shields.io/badge/Kernel-Linux%204.9.337-blue?style=for-the-badge" />   <img src="https://img.shields.io/badge/Architecture-ARM64-green?style=for-the-badge" />   <a href="https://github.com/KazeSU/KazeSU">     <img src="https://img.shields.io/badge/Root-KazeSU-purple?style=for-the-badge" />   </a>   <a href="https://github.com/wxx9248/susfs4ksu">     <img src="https://img.shields.io/badge/SUSFS-2.3.0-orange?style=for-the-badge" />   </a> </p>

---
## 🔥 About

- DS-ACK Exynos9810 Kernel is a custom Linux kernel based on the DS-ACK V1.16 source, developed by [duhan](https://github.com/duhansysl) for the Samsung Exynos 9810 device family.
- This project brings together the KazeSU kernel-based root solution and SUSFS integration, with a focus on compatibility, stability and a clean kernel experience.
- Designed for the Samsung Exynos 9810 device family, with Android 16 (DuhanROM 5.3) as the target environment. 
- This kernel aims to extend the life and capabilities of the Galaxy S9, S9+ and Note 9.

## 📱 Supported Devices

| Device | Model | Codename |
|---|---|---|
| Samsung Galaxy S9 | SM-G960F | starlte |
| Samsung Galaxy S9+ | SM-G965F | star2lte |
| Samsung Galaxy Note 9 | SM-N960F | crownlte |

## ⚙️ Kernel Information

| Component | Details |
|---|---|
| Kernel Version | Linux 4.9.337 |
| Kernel Base | DS-ACK V1.16 |
| Android Target | Android 16 (DuhanRom 5.3) | 
| Root Solution | KazeSU v4.3.0 (35485/6) |
| SUSFS | v2.3.0 |
| Compiler | Google Clang 20.0.0 (R547379) |
| SELinux | Enforcing / Permissive |

## ✨ Features

- KazeSU kernel-based root integration.
- SUSFS v2.3.0 support.
- Multi-manager compatibility.
- SELinux Enforcing/Permissive both support.
- Android 16 / One UI compatibility target.
- Support for all three Exynos9810 International device variants.
- Device-specific kernel image packaging.
- Recovery flashable ZIP support.

## 🛡️ Root Management

**KazeSU**

- KazeSU provides kernel-based root access and an integrated management experience.

- KazeSU v4.3.0 (35485/6)
- Kernel-level root implementation.
- Manager-based root management.
- Multi-manager support.

**Manager:** [KazeSu](https://github.com/kapilxdaa/exynos9810-kernel/releases/download/KazeSu/KazeSU_v1.0.0_35045-arm64-v8a-release.apk)

## 🧩 SUSFS Support

- SUSFS v2.3.0 is integrated into the kernel.
- SUSFS is an addon root hiding framework for KernelSU. The userspace tool ksu_susfs and any KSU module using SUSFS require a SUSFS-patched kernel to work.

## 📥 Installation

1. Download the ZIP from the Releases section .
2. Reboot into a compatible custom recovery.
3. Select the downloaded kernel ZIP.
4. Flash the package.
5. Reboot your device.
6. Install the Manager which you want. (Manager attached in Releases)

## ⚠️ Disclaimer

- Flash at your own risk.
- This kernel is provided without any warranty.
- Always keep a backup of your important data and a known-working boot image.
- This kernel has been tested on the Samsung Galaxy S9+ (SM-G965F) only. The Samsung Galaxy S9 (SM-G960F) and Galaxy Note 9 (SM-N960F) have not been tested because I do not own these devices. Flash the kernel at your own risk. I am not responsible for any bootloop, device malfunction, data loss, or device brick resulting from flashing this kernel.If you successfully flash and boot this kernel on the Galaxy S9 (G960F) or Galaxy Note 9 (N960F), please confirm it with me on Telegram.
- Telegram: https://t.me/Kapilxda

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
- [SUSFS](https://github.com/wxx9248/susfs4ksu)

---

## ⭐ Support Development

If you find this project useful:

- Star ⭐ this repository.
- Report bugs through GitHub Issues.
- Share feedback and compatibility reports.
- Respect the original developers and their contributions.
