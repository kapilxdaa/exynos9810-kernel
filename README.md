<div align="center">

# ⚡ Trishul Kernel

### Custom Linux 4.9.337 kernel for Samsung Exynos 9810

**DS-ACK V1.16 · SukiSU Nova · SUSFS**

<p>
  <img src="https://img.shields.io/badge/Platform-Exynos%209810-blue?style=for-the-badge" alt="Exynos 9810">
  <img src="https://img.shields.io/badge/Kernel-4.9.337-informational?style=for-the-badge" alt="Linux 4.9.337">
  <img src="https://img.shields.io/badge/Root-SukiSU%20Nova-success?style=for-the-badge" alt="SukiSU Nova">
  <img src="https://img.shields.io/badge/SUSFS-Integrated-purple?style=for-the-badge" alt="SUSFS integrated">
</p>
<p>
  <img src="https://img.shields.io/badge/Compiler-Google%20Clang%2020-orange?style=flat-square" alt="Google Clang 20">
  <img src="https://img.shields.io/badge/Architecture-ARM64-lightgrey?style=flat-square" alt="ARM64">
  <img src="https://img.shields.io/badge/License-GPL--2.0-blue?style=flat-square" alt="GPL-2.0">
</p>

*Built for the international Galaxy S9, S9+ and Note9.*

</div>

---

## 📌 About

**Trishul** is a custom kernel project based on **DS-ACK V1.16** for Samsung devices powered by the Exynos 9810 platform. It integrates **SukiSU Nova** and **SUSFS**, with Google Clang 20 as the build toolchain.

> [!IMPORTANT]
> **International variants only.** This source targets the exact models listed below. Do not flash it on unsupported regional or Snapdragon variants.

## 📱 Supported devices

| Device | Model | Codename | Defconfig |
|:--|:--:|:--:|:--|
| Samsung Galaxy S9 | **SM-G960F** | `starlte` | `starlte_defconfig` |
| Samsung Galaxy S9+ | **SM-G965F** | `star2lte` | `star2lte_defconfig` |
| Samsung Galaxy Note9 | **SM-N960F** | `crownlte` | `crownlte_defconfig` |

Only the three international models above are targeted. Other regional/carrier variants, including Snapdragon models, are not supported.

## ✨ Highlights

- 🧩 **DS-ACK V1.16** kernel base
- 🐧 **Linux 4.9.337**
- 🔐 **SukiSU Nova** integrated in the kernel source
- 🛡️ **SUSFS** integration via `CONFIG_KSU_SUSFS`
- 🛠️ **Google Clang 20.0.0-r547379** toolchain
- 🔒 **SELinux Enforcing** by default, with optional Permissive build
- 📦 Individual device image builds
- 📲 Combined flashable ZIP packaging for all three supported devices

## 🚀 Build using GitHub Actions

GitHub Actions is the recommended build method.

1. Open the repository's **Actions** tab.
2. Select the kernel build workflow.
3. Click **Run workflow**.
4. Choose your target device: G960F, G965F, G960F/G965F/N960F package, or the available all-device option.
5. Select the SELinux mode and clean-build option, if shown.
6. Start the build.
7. When the run completes, open its summary and download the generated artifact.

### Build targets

| Option | Target |
|:--:|:--|
| `1` | Galaxy S9 — G960F |
| `2` | Galaxy S9+ — G965F |
| `3` | Galaxy Note9 — N960F |
| All-device package | Combined installer ZIP for the three supported international models |

> [!NOTE]
> Workflow input labels and options can change. The **Run workflow** menu is the source of truth for the options currently available in the repository.

## 🧰 Local build

The build script is `trishul.sh`. Run it from the root of the kernel source tree.

### Requirements

- Linux build environment (Ubuntu recommended)
- Git and standard kernel build dependencies
- `make`, `bc`, `bison`, `flex`, `libssl-dev`, `libelf-dev`, `lz4`, `zip`, `unzip`, `curl`, `wget`
- `bsdiff` for the combined ZIP packaging path
- Sufficient free disk space for source, compiler and build output

The script downloads **Google Clang 20.0.0-r547379** into `../compiler` if it is not already available. Network access is required for this download.

### Build command

```bash
chmod +x trishul.sh
./trishul.sh
```

The script uses its build configuration to select the target and build options. For automated builds, the GitHub Actions workflow supplies the relevant environment variables.

## ⚙️ Build configuration

| Setting | Configuration |
|:--|:--|
| Architecture | `arm64` |
| Kernel version | `4.9.337` |
| Base | DS-ACK V1.16 |
| Compiler | Google Clang 20.0.0-r547379 |
| Root implementation | SukiSU Nova |
| SUSFS | Integrated — `CONFIG_KSU_SUSFS=y` |
| Default SELinux mode | Enforcing |
| Optional SELinux mode | Permissive |

The build script reads the SukiSU Nova version from `drivers/kernelsu/Makefile` and checks for SUSFS through `include/linux/susfs.h`.

## 📂 Build output

| Directory | Contents |
|:--|:--|
| `Apollo/Product/` | Packaged kernel images and release artifacts |
| `Apollo/Out/` | Build output |
| `Apollo/Out/kernelzip/` | Working directory for combined ZIP packaging |

Artifact names include build and target information. Always check the artifact name and device before flashing.

## ⚠️ Flashing and safety

1. Confirm your exact model in **Settings → About phone**.
2. Flash only the image or installer intended for your exact supported model.
3. Back up important data and your current boot/recovery setup.
4. Keep a known-good stock firmware or recovery-based restore method available.
5. Do not interrupt the flashing process.

> [!CAUTION]
> Flashing an incompatible image or interrupting a flash can make your device unbootable. **G960F, G965F and N960F images are not interchangeable.** For a combined installer ZIP, follow its device-detection instructions and verify the detected model.

## 🙏 Credits

- DS-ACK kernel base and original contributors
- SukiSU Nova project and contributors
- SUSFS project and contributors
- Samsung Exynos 9810 kernel and device-tree developers
- Google Android Clang toolchain maintainers

Please retain original copyright notices and license files when redistributing source or binaries.

## 📄 License

This kernel source is distributed under **GNU General Public License v2 (GPL-2.0)**, as indicated by the repository's `COPYING` file. Third-party components may have their own licenses; consult their respective source directories.

## ⚖️ Disclaimer

This project is provided **as-is**, without warranty of any kind. The maintainer is not responsible for bricked devices, data loss, hardware damage or other issues resulting from building, installing or using this kernel. You are responsible for verifying device compatibility and understanding the risks before flashing.

---

<div align="center">

**Maintained by [kapilxda](https://github.com/kapilxdaa)**

*Trishul Kernel · Exynos 9810 International*

</div>
