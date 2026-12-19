 <div align="center">

# DS-ACK Exynos9810 Kernel

**A custom Linux 4.9.337 kernel for Samsung Exynos 9810 devices.**

[![KazeSU](https://img.shields.io/badge/KazeSU-v4.3.0-green)](https://github.com/KazeSU/KazeSU)
[![SUSFS](https://img.shields.io/badge/SUSFS-v2.3.0-brightgreen)](https://github.com/wxx9248/susfs4ksu)
[![Compiler](https://img.shields.io/badge/Compiler-Google%20Clang%2020.0.0-informational)](https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/)

</div>

---

## 📖 Overview

DS-ACK is a custom kernel project based on the Samsung Exynos 9810 platform.

This project is forked from the latest available source of **Duhan's Exynos9810 Kernel**, based on **DS-ACK V1.16**.

The fork maintains the upstream project's foundation and device support while incorporating its own integrations, configurations, and build-related modifications, including **KazeSU v4.3.0** and **SUSFS v2.3.0**.

### Upstream Project & Attribution

The original kernel source and DS-ACK V1.16 development belong to their respective upstream author and contributors.

- **Upstream Developer:** Duhan
- **Upstream Project:** [Duhan Exynos9810 Kernel](https://github.com/duhansysl/exynos9810-kernel)
- **Upstream Base:** DS-ACK V1.16
- **This Project:** A community fork with additional integrations and modifications.

This repository is independently maintained as a fork. It is not presented as the original upstream project or as an official release by the upstream developer.

All original copyright notices, license files, and applicable attributions remain subject to their respective licenses.

## 📱 Supported Devices

| Device | Model | Codename |
|:---|:---:|:---:|
| Samsung Galaxy S9 | SM-G960F | `starlte` |
| Samsung Galaxy S9+ | SM-G965F | `star2lte` |
| Samsung Galaxy Note9 | SM-N960F | `crownlte` |

## ⚙️ Kernel Information

| Component | Version / Details |
|:---|:---|
| Kernel Version | Linux 4.9.337 |
| Kernel Release | DS-ACK V1.16 |
| Architecture | ARM64 |
| Root Solution | KazeSU v4.3.0 |
| SUSFS | v2.3.0 |
| Compiler | Google Clang 20.0.0 (R547379) |
| SELinux | Enforcing |
| Android Platform Target | Android 16 |

## ✨ Features

- KazeSU integration
- SUSFS v2.3.0 integration
- SELinux Enforcing support
- Exynos9810 device support
- Google Clang 20.0.0 toolchain
- Single-device and all-device build options
- Device detection during ZIP installation
- Differential patch-based kernel packaging

## 📝 Changelog

### Version 1.16

- Updated KernelSU-Next to legacy v3.4.2 (33355) with Linux 4.9 backports and Exynos 9810 compatibility patches.
- Reported UAPI version 5 to match the released KernelSU-Next Manager v3.4.2.
- Reverted minimum/idle GPU frequency (and lower thermal throttling steps) from 338 MHz back to 260 MHz for SDHMS SIOP policy compliance and better idle power/thermal efficiency.

## 🔒 Pinned Sources

To keep builds consistent, the following source revisions are pinned.

### KazeSU

| Detail | Value |
|:---|:---|
| Version | `v4.3.0` |
| Commit | `62ec6a9dec4876ac99d7c482dd86a6d9fb95c50f` |
| Source | [KazeSU Repository](https://github.com/KazeSU/KazeSU) |

### SUSFS

| Detail | Value |
|:---|:---|
| Version | `v2.3.0` |
| Branch | `kernel-4.9-v2` |
| Commit | `71345ded5af28f55d76ebcdc7a9df9cea56111e1` |
| Source | [SUSFS Repository](https://github.com/wxx9248/susfs4ksu) |

The expected SUSFS version and source revision are recorded in `SUSFS.lock` and checked during the build process.

## 🛠️ Build Instructions

Start the build using:

```bash
bash apollo.sh
```

The build script provides the available device and build configuration options.

### Build Options

| Option | Target | Output |
|:---:|:---|:---|
| 1 | Galaxy S9 (G960F) | Single-device IMG |
| 2 | Galaxy S9+ (G965F) | Single-device IMG |
| 3 | Galaxy Note9 (N960F) | Single-device IMG |
| 4 | All supported devices | Universal ZIP |
| 5 | Exit | — |

## 📦 Build Output

### Single-device build

```text
DS-ACK-V1.16-G965F-19122026-KazeSU-SUSFS-R10.img
```

### All-device build

```text
DS-ACK-V1.16-EXY9810-19122026-KazeSU-SUSFS-R10.zip
```

The all-device package uses the G960F base image and includes device-specific differential patches for G965F and N960F.

## 📲 Installation

1. Download the ZIP package for all supported devices.
2. Boot into a compatible custom recovery.
3. Flash the kernel ZIP.
4. Reboot your device.
5. Verify the installed kernel and root manager.

**Important:** Always keep a backup of your current boot image before flashing. Flash only on supported Exynos9810 devices.

## 📚 Sources & References

| Project | Repository |
|:---|:---|
| Upstream Duhan Kernel | [duhansysl/exynos9810-kernel](https://github.com/duhansysl/exynos9810-kernel) |
| Apollo | [ananjaser1211/Apollo](https://github.com/ananjaser1211/Apollo) |
| This Fork | [kapilxdaa/exynos9810-kernel](https://github.com/kapilxdaa/exynos9810-kernel) |
| KazeSU | [KazeSU/KazeSU](https://github.com/KazeSU/KazeSU) |
| SUSFS | [wxx9248/susfs4ksu](https://github.com/wxx9248/susfs4ksu) |

## 🙏 Credits

Special thanks to:

- **Duhan** — Original Exynos9810 kernel and DS-ACK development
- **ananjaser1211** — Apollo kernel project
- **KazeSU contributors** — KazeSU development
- **SUSFS contributors** — SUSFS development
- **Exynos9810 community** — Contributions, testing and development

## ⚠️ Disclaimer

This project is an independently maintained fork and is not an official release of the upstream project.

All original source code remains subject to its respective copyright and license terms. Modifications and additional integrations in this fork are maintained separately.

This kernel is provided "as is", without warranty. The maintainers of this fork are not the original authors of upstream components. Users flash and use the kernel at their own risk.
