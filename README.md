# Trishul Kernel for Exynos 9810

A custom Linux kernel based on **DS-ACK V1.16** for Samsung Exynos 9810 international devices, with **SukiSU Nova** and **SUSFS** integration.

> **Device scope:** International variants only. This source is intended for the Galaxy S9, Galaxy S9+, and Galaxy Note9 listed below. Do not flash it on other Exynos 9810 variants.

## Supported devices

| Device | Model | Device codename | Defconfig |
|---|---|---|---|
| Samsung Galaxy S9 | SM-G960F | starlte | `starlte_defconfig` |
| Samsung Galaxy S9+ | SM-G965F | star2lte | `star2lte_defconfig` |
| Samsung Galaxy Note9 | SM-N960F | crownlte | `crownlte_defconfig` |

Only the international models above are targeted. Other regional/carrier variants (including Snapdragon models) are not supported by this project.

## Features

- Linux kernel **4.9.337**
- DS-ACK **V1.16** base
- **SukiSU Nova** integrated in the kernel source
- **SUSFS** integration, enabled through `CONFIG_KSU_SUSFS`
- Google Clang **20.0.0-r547379** toolchain
- SELinux build modes:
  - **Enforcing** (default)
  - **Permissive** (optional)
- Individual device image builds
- Combined flashable ZIP build for all three supported international devices (when enabled by the workflow)

## Build with GitHub Actions

The recommended build method is GitHub Actions.

1. Open the repository's **Actions** tab.
2. Select the kernel build workflow.
3. Choose **Run workflow**.
4. Select the target device (G960F, G965F, N960F, or the all-device ZIP option if offered).
5. Select the SELinux mode and clean-build option if those inputs are available.
6. Start the workflow and wait for it to complete.
7. Download the generated artifact from the completed workflow run.

Available build targets in the build script:

- `1` — Galaxy S9 (G960F)
- `2` — Galaxy S9+ (G965F)
- `3` — Galaxy Note9 (N960F)
- All international devices — combined installer ZIP (workflow/package option)

Build workflow inputs may change; the workflow's own dispatch menu is the source of truth for currently available options.

## Local build

The build script is `trishul.sh`. It expects to be run from the root of the kernel source tree.

### Requirements

- Linux build environment (Ubuntu recommended)
- Git and standard kernel build dependencies
- `make`, `bc`, `bison`, `flex`, `libssl-dev`, `libelf-dev`, ` lz4`, `zip`, `unzip`, `curl`, `wget`, and `bsdiff` (required for the combined ZIP packaging path)
- Sufficient free disk space for the source, compiler, and build output

The script downloads Google Clang 20.0.0-r547379 into `../compiler` if it is not already present. Ensure the build environment has network access for this download.

### Run

From the repository root:

```bash
chmod +x trishul.sh
./trishul.sh
```

The script selects the target and build options through its interactive/CI configuration. For automated builds, the workflow sets the relevant environment variables.

## Build configuration

| Setting | Value |
|---|---|
| Architecture | `arm64` |
| Kernel version | `4.9.337` |
| Compiler | Google Clang 20.0.0-r547379 |
| Root implementation | SukiSU Nova |
| SUSFS | Integrated; `CONFIG_KSU_SUSFS=y` |
| Default SELinux mode | Enforcing |
| Optional SELinux mode | Permissive |

The script reads the SukiSU Nova version from `drivers/kernelsu/Makefile` and detects SUSFS from `include/linux/susfs.h`.

## Output

Build outputs are placed under:

- `Apollo/Product/` — packaged kernel images and release artifacts
- `Apollo/Out/` — intermediate/final build output
- `Apollo/Out/kernelzip/` — working directory for combined ZIP packaging

Exact artifact names include the kernel version, device, build date, and enabled integration suffixes.

## Flashing

- Confirm your exact model in **Settings → About phone** before flashing.
- Use only the image or installer ZIP built for your exact supported model.
- Make a complete backup of important data and your current boot/recovery setup.
- Ensure you have a known-good stock or recovery-based restore method available.
- Flash at your own risk. An incompatible image or interrupted flash can leave the device unable to boot.

Do not flash a G960F image on a G965F or N960F, or vice versa. For a combined installer ZIP, follow the installer's device-detection instructions and verify that it identifies your model correctly.

## Credits

- DS-ACK kernel base and its original contributors
- SukiSU Nova project and contributors
- SUSFS project and contributors
- Samsung Exynos 9810 kernel developers and device-tree contributors
- Google Android Clang toolchain maintainers

Please retain the original copyright notices and license files when redistributing source or binaries.

## License

This kernel source is distributed under **GNU General Public License v2 (GPL-2.0)** as indicated by the repository's `COPYING` file. Third-party components may carry their own licenses; consult their respective source directories for details.

## Disclaimer

This project is provided **as-is**, without warranty of any kind. The maintainer is not responsible for bricked devices, data loss, hardware damage, or other issues resulting from building, installing, or using this kernel. You are responsible for checking device compatibility and understanding the risks before flashing.

---

**Maintainer:** kapilxda  
**Project:** Trishul — Exynos 9810 International Kernel
