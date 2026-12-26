#!/bin/bash
#
# Trishul Build Script V1.0
# For Exynos9810 (International Only - SukiSU Nova + SUSFS)
# Forked from Exynos8890 Script
# Coded by AnanJaser1211 @ 2019-2022
# Modified by kapilxda
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Main Dir
CR_DIR=$(pwd)
# Compiler Dir
CR_TC=../compiler
# Target ARCH
CR_ARCH=arm64
# Define proper arch and dir for dts files
CR_DTS=arch/$CR_ARCH/boot/dts/exynos
# Define boot.img out dir
CR_OUT=$CR_DIR/Apollo/Out
CR_PRODUCT=$CR_DIR/Apollo/Product
# Kernel Zip Package
CR_ZIP=$CR_DIR/Apollo/kernelzip
CR_OUTZIP=$CR_OUT/kernelzip
# Persistent A.I.K Location
CR_AIK=$CR_DIR/Apollo/A.I.K
# Main Ramdisk Location
CR_RAMDISK=$CR_DIR/Apollo/Ramdisk
# Compiled image name and location (Image/zImage)
CR_KERNEL=$CR_DIR/arch/$CR_ARCH/boot/Image
# Compiled dtb by dtbtool
CR_DTB=$CR_DIR/arch/$CR_ARCH/boot/dtb.img
# defconfig dir
CR_DEFCONFIG=$CR_DIR/arch/$CR_ARCH/configs
# Kernel Name and Version
CR_VERSION=V1.0
CR_NAME=Trishul
# Thread count
CR_JOBS=$(nproc --all)
# Target Android version
CR_ANDROID=q
CR_PLATFORM=13.0.0
# Current Date
CR_DATE=${CR_BUILD_DATE:-$(date +%d.%m.%Y)}

# General init
# Root: SukiSU Nova, vendored in drivers/kernelsu (SUSFS inline hooks)
CR_KSU_MAKEFILE=$CR_DIR/drivers/kernelsu/Makefile
KSU_VERSION=$(awk '$1=="KSU_VERSION" {print $3; exit}' "$CR_KSU_MAKEFILE" 2>/dev/null)
KSU_VERSION_FULL=$(awk '$1=="KSU_VERSION_FULL" {print $3; exit}' "$CR_KSU_MAKEFILE" 2>/dev/null)
export ANDROID_MAJOR_VERSION=$CR_ANDROID
export PLATFORM_VERSION=$CR_PLATFORM
export ARCH=$CR_ARCH

##########################################
# Device specific Variables (International Only)
CR_CONFIG_G960=starlte_defconfig
CR_VARIANT_G960F=G960F

CR_CONFIG_G965=star2lte_defconfig
CR_VARIANT_G965F=G965F

CR_CONFIG_N960=crownlte_defconfig
CR_VARIANT_N960F=N960F

# Common configs
CR_CONFIG_9810=exynos9810_defconfig
CR_CONFIG_SPLIT=NULL
CR_CONFIG_APOLLO=apollo_defconfig
CR_CONFIG_INTL=eur_defconfig

# Fixed Build Settings (SukiSU Nova Always Enabled)
# SELinux mode: "enforcing" (default) or "permissive". CI sets CR_SELINUX_MODE.
CR_SELINUX_MODE=${CR_SELINUX_MODE:-enforcing}
case "$CR_SELINUX_MODE" in
	enforcing) CR_SELINUX_LABEL="Enforcing" ;;
	permissive) CR_SELINUX_LABEL="Permissive" ;;
	*) echo " Unknown CR_SELINUX_MODE: $CR_SELINUX_MODE (use enforcing or permissive)"; exit 1 ;;
esac

# Filesystem selection: build exactly one filesystem variant.
CR_FS_TYPE=${CR_FS_TYPE:-EROFS}
CR_FS_TYPE=$(printf '%s' "$CR_FS_TYPE" | tr '[:lower:]' '[:upper:]')
case "$CR_FS_TYPE" in
	EXT4|EROFS) ;;
	*) echo " Unknown CR_FS_TYPE: $CR_FS_TYPE (use EXT4 or EROFS)"; exit 1 ;;
esac
CR_KSU="y"
CR_MKZIP="n"
SUSFS_DETECTED="n"
SUSFS_VERSION=""

# Default Compilation
DEFAULT_TARGET=2   # star2lte (Galaxy S9+)
DEFAULT_CLEAN=n    # dirty
#####################################################

# Auto-Detect SUSFS from Kernel Source
DETECT_SUSFS()
{
	if [ -f "$CR_DIR/include/linux/susfs.h" ]; then
		SUSFS_DETECTED="y"
		SUSFS_VERSION=$(grep -oP '(?<=#define SUSFS_VERSION ")[^"]+' "$CR_DIR/include/linux/susfs.h" 2>/dev/null)
	else
		SUSFS_DETECTED="n"
		SUSFS_VERSION=""
	fi
}

# Compiler Setup (Google Clang 20.0.0-r547379)
BUILD_COMPILER()
{
	CR_CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/main/clang-r547379.tar.gz
	CR_CLANG=$CR_TC/clang-20.0.0-r547379

	if [ ! -d "$CR_CLANG/bin" ] || [ ! -d "$CR_CLANG/lib" ]; then
		echo " "
		echo " $CR_CLANG compiler is missing"
		echo " "
		if [ "$GITHUB_ACTIONS" = "true" ] || [ "$CI" = "true" ]; then
			TC_DL="y"
		else
			read -p "Download Google Clang 20.0.0-r547379? (y/n) > " TC_DL
		fi
		if [[ "$TC_DL" =~ ^[yY]$ ]]; then
			echo "Checking URL validity..."
			if curl --output /dev/null --silent --head --fail "$CR_CLANG_URL"; then
				echo "URL exists: $CR_CLANG_URL"
				echo "Downloading $CR_CLANG"
				mkdir -p "$CR_TC"
				rm -rf "$CR_CLANG"
				mkdir -p "$CR_CLANG"
				wget -qO- "$CR_CLANG_URL" | tar -xz -C "$CR_CLANG"
				if [ $? -ne 0 ]; then
					echo "Download failed or was incomplete"
					echo "Setup Compiler and try again"
					exit 1
				fi
				echo "Compiler Downloaded."
			else
				echo "Invalid URL: $CR_CLANG_URL"
				exit 1
			fi
		else
			echo " Aborting "
			echo " Setup Compiler and try again"
			exit 1
		fi
	fi

	# Clang 20 Features
	export CONFIG_THINLTO=y
	export CONFIG_UNIFIEDLTO=y
	export CONFIG_LLVM_MLGO_REGISTER=y
	export CONFIG_LLVM_POLLY=y
	export CONFIG_LLVM_DFA_JUMP_THREAD=y

	export PATH=$CR_CLANG/bin:$CR_CLANG/lib:${PATH}
	export CC=$CR_CLANG/bin/clang
	export REAL_CC=$CR_CLANG/bin/clang
	export LD=$CR_CLANG/bin/ld.lld
	export AR=$CR_CLANG/bin/llvm-ar
	export NM=$CR_CLANG/bin/llvm-nm
	export OBJCOPY=$CR_CLANG/bin/llvm-objcopy
	export OBJDUMP=$CR_CLANG/bin/llvm-objdump
	export READELF=$CR_CLANG/bin/llvm-readelf
	export STRIP=$CR_CLANG/bin/llvm-strip
	export LLVM=1
	export KALLSYMS_EXTRA_PASS=1
	export ARCH=arm64 && export SUBARCH=arm64
	compile="make ARCH=arm64 CC=clang"
	CR_COMPILER_ARG="$CR_CLANG"
}

# Clean-up Function
BUILD_CLEAN()
{
	if [[ "$CR_CLEAN" =~ ^[yY]$ ]]; then
		$compile clean && $compile mrproper
		rm -rf "$CR_DTB" "$CR_KERNEL"
		rm -rf $CR_DTS/.*.tmp $CR_DTS/.*.cmd $CR_DTS/*.dtb
		rm -rf "$CR_DIR/.config"
		rm -rf "$CR_OUT"/*.img "$CR_OUT"/*.zip
	else
		rm -rf "$CR_DTB" "$CR_KERNEL"
		rm -rf $CR_DTS/.*.tmp $CR_DTS/.*.cmd $CR_DTS/*.dtb
		rm -rf "$CR_DIR/.config" "$CR_DIR/.version"
	fi
}

# Kernel Name Function
BUILD_IMAGE_NAME()
{
	CR_IMAGE_NAME=$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_DATE
	zver=$CR_NAME-$CR_VERSION-Exynos9810-$CR_DATE
}

# Build options
BUILD_OPTIONS()
{
	local ENV_TYPE="Dirty Build"
	[[ "$CR_CLEAN" =~ ^[yY]$ ]] && ENV_TYPE="Clean Build"

	echo "----------------------------------------------"
	echo " Trishul Kernel Build Options"
	echo "----------------------------------------------"
	printf " %-16s - %s\n" "Kernel" "$CR_IMAGE_NAME"
	printf " %-16s - %s\n" "Device" "$CR_VARIANT"
	printf " %-16s - %s\n" "Compiler" "$CR_COMPILER_ARG"
	printf " %-16s - %s\n" "Env" "$ENV_TYPE"
	printf " %-16s - %s\n" "SELinux" "$CR_SELINUX_LABEL"
	printf " %-16s - %s\n" "Filesystem" "$CR_FS_TYPE"
	KSU_DISPLAY_VERSION=$(printf "%s" "$KSU_VERSION_FULL" | sed -E "s/^(v[0-9]+\.[0-9]+\.[0-9]+).*/\1/")
	printf " %-16s - %s (%s)\n" "SukiSU Nova" "${KSU_DISPLAY_VERSION:-$KSU_VERSION_FULL}" "$KSU_VERSION"
	if [ "$SUSFS_DETECTED" = "y" ]; then
		printf " %-16s - %s\n" "SUSFS Version" "${SUSFS_VERSION:-Enabled}"
	fi
	echo "----------------------------------------------"
}

# Config Generation Function
BUILD_GENERATE_CONFIG()
{
	echo "----------------------------------------------"
	echo " Generating defconfig for $CR_VARIANT"
	echo " "
	BUILD_CLEAN
	if [ -e "$CR_DEFCONFIG/tmp_defconfig" ]; then
		echo " Clean-up old config "
		rm -rf "$CR_DEFCONFIG/tmp_defconfig"
	fi
	echo " Base	- $CR_CONFIG "
	cp -f "$CR_DEFCONFIG/$CR_CONFIG" "$CR_DEFCONFIG/tmp_defconfig"
	if [ "$CR_CONFIG_SPLIT" = "NULL" ]; then
		echo " No split config support! "
	else
		echo " Device - $CR_CONFIG_SPLIT "
		cat "$CR_DEFCONFIG/$CR_CONFIG_SPLIT" >> "$CR_DEFCONFIG/tmp_defconfig"
	fi
	echo " Region	- $CR_CONFIG_REGION "
	cat "$CR_DEFCONFIG/$CR_CONFIG_REGION" >> "$CR_DEFCONFIG/tmp_defconfig"
	echo " Apollo	- $CR_CONFIG_APOLLO "
	cat "$CR_DEFCONFIG/$CR_CONFIG_APOLLO" >> "$CR_DEFCONFIG/tmp_defconfig"

	echo " Building SELinux $CR_SELINUX_LABEL Kernel"
	if [ "$CR_SELINUX_MODE" = "permissive" ]; then
		echo "CONFIG_ALWAYS_PERMISSIVE=y" >> "$CR_DEFCONFIG/tmp_defconfig"
	else
		echo "# CONFIG_ALWAYS_PERMISSIVE is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
	fi

	echo " Selecting $CR_FS_TYPE filesystem"
	if [ "$CR_FS_TYPE" = "EXT4" ]; then
		echo "CONFIG_EXT4_FS=y" >> "$CR_DEFCONFIG/tmp_defconfig"
		echo "# CONFIG_EROFS_FS is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
	else
		echo "# CONFIG_EXT4_FS is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
		echo "CONFIG_EROFS_FS=y" >> "$CR_DEFCONFIG/tmp_defconfig"
	fi

	echo " Building SukiSU Nova"
	if [ ! -f "$CR_KSU_MAKEFILE" ] || [ "$SUSFS_DETECTED" != "y" ]; then
		echo " SukiSU Nova or SUSFS sources are missing. Abort "
		exit 1
	fi
	echo " Building SUSFS (${SUSFS_VERSION:-auto})"
	echo "CONFIG_KSU=y" >> "$CR_DEFCONFIG/tmp_defconfig"
	echo "CONFIG_KSU_SUSFS=y" >> "$CR_DEFCONFIG/tmp_defconfig"

	# LOCALVERSION is taken from CR_IMAGE_NAME, so the CI run number is added later
	CR_IMAGE_NAME=$CR_IMAGE_NAME-SukiSU-SUSFS-$CR_FS_TYPE
	zver=$zver-SukiSU-SUSFS-$CR_FS_TYPE
	zver_installer=$zver
	if [ -n "$CR_BUILD_RUN_NUMBER" ]; then
		zver=$zver-R$CR_BUILD_RUN_NUMBER
	fi

	echo " $CR_VARIANT config generated "
	echo " "
	CR_CONFIG=tmp_defconfig
}

# Kernel information Function
BUILD_OUT()
{
	local ENV_TYPE="Dirty Build"
	[[ "$CR_CLEAN" =~ ^[yY]$ ]] && ENV_TYPE="Clean Build"

	echo "----------------------------------------------"
	echo " Trishul Kernel Build Summary"
	echo "----------------------------------------------"
	printf " %-16s - %s\n" "Kernel" "$CR_IMAGE_NAME"
	printf " %-16s - %s\n" "Device" "$CR_VARIANT"
	printf " %-16s - %s\n" "Compiler" "$CR_COMPILER_ARG"
	printf " %-16s - %s\n" "Env" "$ENV_TYPE"
	printf " %-16s - %s\n" "SELinux" "$CR_SELINUX_LABEL"
	KSU_DISPLAY_VERSION=$(printf "%s" "$KSU_VERSION_FULL" | sed -E "s/^(v[0-9]+\.[0-9]+\.[0-9]+).*/\1/")
	printf " %-16s - %s (%s)\n" "SukiSU Nova" "${KSU_DISPLAY_VERSION:-$KSU_VERSION_FULL}" "$KSU_VERSION"
	if [ "$SUSFS_DETECTED" = "y" ]; then
		printf " %-16s - %s\n" "SUSFS Version" "${SUSFS_VERSION:-Enabled}"
	fi
	echo "----------------------------------------------"
	echo " $CR_VARIANT kernel build finished."
	printf " %-16s - %s Kb\n" "Compiled DTB" "$sizdT"
	printf " %-16s - %s Kb\n" "Kernel Image" "$sizT"
	printf " %-16s - %s Kb\n" "Boot Image" "$sizkT"
	printf " %-16s - %s\n" "Output" "$CR_PRODUCT/$CR_OUT_NAME.img"
	echo "----------------------------------------------"
}

# Kernel Compile Function
BUILD_ZIMAGE()
{
	echo "----------------------------------------------"
	echo " "
	echo "Building zImage for $CR_VARIANT"
	export LOCALVERSION=-${CR_IMAGE_NAME%-SUSFS}
	echo "Make $CR_CONFIG"
	$compile $CR_CONFIG
	# Stop if the generated .config does not match the requested SELinux mode
	CR_GOT_MODE=enforcing
	grep -q "^CONFIG_ALWAYS_PERMISSIVE=y" "$CR_DIR/.config" && CR_GOT_MODE=permissive
	if [ "$CR_GOT_MODE" != "$CR_SELINUX_MODE" ]; then
		echo " SELinux mode mismatch: wanted $CR_SELINUX_MODE, got $CR_GOT_MODE. Abort "
		exit 1
	fi
	if [ "$CR_FS_TYPE" = "EXT4" ]; then
		grep -q '^CONFIG_EXT4_FS=y' "$CR_DIR/.config" && ! grep -q '^CONFIG_EROFS_FS=y' "$CR_DIR/.config" || {
			echo " Filesystem config mismatch: expected EXT4 only. Abort "
			exit 1
		}
	else
		grep -q '^CONFIG_EROFS_FS=y' "$CR_DIR/.config" && ! grep -q '^CONFIG_EXT4_FS=y' "$CR_DIR/.config" || {
			echo " Filesystem config mismatch: expected EROFS only. Abort "
			exit 1
		}
	fi
	echo "Verified filesystem configuration: $CR_FS_TYPE"
	echo "Make Kernel with $CR_COMPILER_ARG"
	$compile -j$CR_JOBS
	if [ ! -e "$CR_KERNEL" ]; then
		echo "Image Failed to Compile"
		echo " Abort "
		exit 1
	fi
	sizT=$(du -k "$CR_KERNEL" | cut -f1)
	echo " "
	echo "----------------------------------------------"
}

# Device-Tree compile Function
BUILD_DTB()
{
	echo "----------------------------------------------"
	echo " "
	echo "Checking DTB for $CR_VARIANT"
	if [ ! -e "$CR_DTB" ]; then
		echo "DTB Failed to Compile"
		echo " Abort "
		exit 1
	else
		echo "DTB Compiled at $CR_DTB"
	fi
	rm -rf $CR_DTS/.*.tmp $CR_DTS/.*.cmd $CR_DTS/*.dtb
	sizdT=$(du -k "$CR_DTB" | cut -f1)
	echo " "
	echo "----------------------------------------------"
}

# Ramdisk Function
PACK_BOOT_IMG()
{
	echo "----------------------------------------------"
	echo " "
	echo "Building Boot.img for $CR_VARIANT"
	cp -rf "$CR_RAMDISK"/* "$CR_AIK"
	mv "$CR_KERNEL" "$CR_AIK/split_img/boot.img-zImage"
	mv "$CR_DTB" "$CR_AIK/split_img/boot.img-dtb"
	"$CR_AIK/repackimg.sh"
	if [ ! -e "$CR_AIK/image-new.img" ]; then
		echo "Boot Image Failed to pack"
		echo " Abort "
		exit 1
	fi
	CR_OUT_NAME=$CR_IMAGE_NAME${CR_BUILD_RUN_NUMBER:+-R$CR_BUILD_RUN_NUMBER}
	echo -n "SEANDROIDENFORCE" >> "$CR_AIK/image-new.img"
	mkdir -p "$CR_PRODUCT" "$CR_OUT"
	cp "$CR_AIK/image-new.img" "$CR_PRODUCT/$CR_OUT_NAME.img"
	mv "$CR_AIK/image-new.img" "$CR_OUT/$CR_OUT_NAME.img"
	sizkT=$(du -k "$CR_OUT/$CR_OUT_NAME.img" | cut -f1)
	echo " "
	"$CR_AIK/cleanup.sh"
	BUILD_CLEAN
}

# Single Target Build Function
BUILD()
{
	if [ "$CR_TARGET" = "1" ]; then
		echo " Galaxy S9 INTL"
		CR_CONFIG_SPLIT=$CR_CONFIG_G960
		CR_CONFIG_REGION=$CR_CONFIG_INTL
		CR_VARIANT=$CR_VARIANT_G960F
		export "CONFIG_MACH_EXYNOS9810_STARLTE_EUR_OPEN=y"
	fi
	if [ "$CR_TARGET" = "2" ]; then
		echo " Galaxy S9+ INTL"
		CR_CONFIG_SPLIT=$CR_CONFIG_G965
		CR_CONFIG_REGION=$CR_CONFIG_INTL
		CR_VARIANT=$CR_VARIANT_G965F
		export "CONFIG_MACH_EXYNOS9810_STAR2LTE_EUR_OPEN=y"
	fi
	if [ "$CR_TARGET" = "3" ]; then
		echo " Galaxy Note9 INTL"
		CR_CONFIG_SPLIT=$CR_CONFIG_N960
		CR_CONFIG_REGION=$CR_CONFIG_INTL
		CR_VARIANT=$CR_VARIANT_N960F
		export "CONFIG_MACH_EXYNOS9810_CROWNLTE_EUR_OPEN=y"
	fi
	CR_CONFIG=$CR_CONFIG_9810
	DETECT_SUSFS
	BUILD_COMPILER
	BUILD_CLEAN
	BUILD_IMAGE_NAME
	BUILD_GENERATE_CONFIG
	BUILD_OPTIONS
	BUILD_ZIMAGE
	BUILD_DTB
	if [ "$CR_MKZIP" = "y" ]; then
		echo " Start Build ZIP Process "
		PACK_KERNEL_ZIP
	else
		PACK_BOOT_IMG
		BUILD_OUT
	fi
}

# Multi-Target Build Function (All International Devices -> Single Flashable ZIP)
BUILD_ALL()
{
	echo "----------------------------------------------"
	echo " Compiling ALL International targets ($CR_SELINUX_LABEL + SukiSU Nova)"
	CR_MKZIP="y"

	CR_TARGET=1
	BUILD
	export -n "CONFIG_MACH_EXYNOS9810_STARLTE_EUR_OPEN"

	# Switch to incremental for remaining devices so CI doesn't rebuild from scratch 3 times
	CR_CLEAN="n"

	CR_TARGET=2
	BUILD
	export -n "CONFIG_MACH_EXYNOS9810_STAR2LTE_EUR_OPEN"

	CR_TARGET=3
	BUILD
	export -n "CONFIG_MACH_EXYNOS9810_CROWNLTE_EUR_OPEN"
}

# Preconfigured Debug build
BUILD_DEBUG()
{
	echo "----------------------------------------------"
	echo " DEBUG : Debug build initiated "
	CR_TARGET=2
	CR_SELINUX="2"
	CR_KSU="y"
	CR_CLEAN="n"
	CR_MKZIP="n"
	echo " DEBUG : Variant  : $CR_VARIANT_G965F"
	echo " DEBUG : Compiler : Google Clang 20.0.0-r547379"
	echo " DEBUG : SELinux  : $CR_SELINUX_LABEL"
	echo " DEBUG : SukiSU   : Enabled"
	echo " DEBUG : Clean    : $CR_CLEAN"
	echo "----------------------------------------------"
	BUILD
	echo "----------------------------------------------"
	echo " DEBUG : build completed "
	echo "----------------------------------------------"
	exit 0
}

# Pack All International Images into a Single ZIP
PACK_KERNEL_ZIP()
{
	echo "----------------------------------------------"
	echo " Packing ZIP "

	CR_BASE_KERNEL=$CR_OUTZIP/floyd/G960F-kernel
	CR_BASE_DTB=$CR_OUTZIP/floyd/G960F-dtb

	# Check bsdiff
	if ! dpkg-query -W -f='${Status}' bsdiff 2>/dev/null | grep -q "ok installed"; then
		echo "bsdiff is missing and is required for ZIP Packaging."
		if [ "$GITHUB_ACTIONS" = "true" ] || [ "$CI" = "true" ]; then
			INSTALL_BSDIFF="y"
		else
			read -p "Do you want to install bsdiff? This requires sudo privileges. (y/n) > " INSTALL_BSDIFF
		fi
		if [[ "$INSTALL_BSDIFF" =~ ^[yY]$ ]]; then
			echo "Installing bsdiff..."
			sudo apt-get update && sudo apt-get install -y bsdiff
			if ! dpkg-query -W -f='${Status}' bsdiff 2>/dev/null | grep -q "ok installed"; then
				echo "Failed to install bsdiff. Please try installing it manually."
				exit 1
			fi
		else
			echo "Please install bsdiff with sudo apt install bsdiff and try again."
			exit 1
		fi
	fi

	# Initialize with base image (G960F / starlte)
	if [ "$CR_TARGET" = "1" ]; then
		echo " Kernel Zip Packager - Base Target (G960F) "
		rm -rf "$CR_OUTZIP"
		mkdir -p "$CR_OUT"
		cp -r "$CR_ZIP" "$CR_OUTZIP"
		if [ ! -e "$CR_KERNEL" ] || [ ! -e "$CR_DTB" ]; then
			echo " Kernel or DTB not found! Abort "
			exit 1
		fi
		cp "$CR_KERNEL" "$CR_BASE_KERNEL"
		cp "$CR_DTB" "$CR_BASE_DTB"
	else
		echo " Generating Patch kernel for $CR_VARIANT "
		if [ ! -e "$CR_KERNEL" ] || [ ! -e "$CR_DTB" ]; then
			echo " Kernel or DTB not found! Abort "
			exit 1
		fi
		bsdiff "$CR_BASE_KERNEL" "$CR_KERNEL" "$CR_OUTZIP/floyd/$CR_VARIANT-kernel"
		if [ ! -e "$CR_OUTZIP/floyd/$CR_VARIANT-kernel" ]; then
			echo "ERROR: bsdiff $CR_BASE_KERNEL $CR_KERNEL $CR_OUTZIP/floyd/$CR_VARIANT-kernel Failed!"
			exit 1
		fi
		bsdiff "$CR_BASE_DTB" "$CR_DTB" "$CR_OUTZIP/floyd/$CR_VARIANT-dtb"
		if [ ! -e "$CR_OUTZIP/floyd/$CR_VARIANT-dtb" ]; then
			echo "ERROR: bsdiff $CR_BASE_DTB $CR_DTB $CR_OUTZIP/floyd/$CR_VARIANT-dtb Failed!"
			exit 1
		fi
	fi

	# Generate installer metadata from the actual source/build selections.
	LINUX_VERSION=$(make -s kernelversion)
	KSU_DISPLAY_VERSION=$(printf '%s' "$KSU_VERSION_FULL" | sed -E 's/^(v[0-9]+\.[0-9]+\.[0-9]+).*/\1/')
	[ -n "$LINUX_VERSION" ] || { echo "ERROR: Could not determine Linux kernel version."; exit 1; }
	[ -n "$KSU_DISPLAY_VERSION" ] || { echo "ERROR: Could not determine SukiSU Nova version."; exit 1; }
	[ -n "$KSU_VERSION" ] || { echo "ERROR: Could not determine SukiSU Nova version code."; exit 1; }
	[ -n "$SUSFS_VERSION" ] || { echo "ERROR: Could not determine SUSFS version."; exit 1; }
	cat > "$CR_OUTZIP/floyd/installer-info" <<EOF
LINUX_VERSION=$LINUX_VERSION
CR_VERSION=$CR_NAME-$CR_VERSION
KSU_VERSION=$KSU_DISPLAY_VERSION ($KSU_VERSION)
SUSFS_VERSION=$SUSFS_VERSION
SELINUX=$CR_SELINUX_LABEL
FILESYSTEM=$CR_FS_TYPE
EOF

	# Final kernel build (N960F / crownlte)
	if [ "$CR_TARGET" = "3" ]; then
		echo " Generating ZIP Package for $zver"
		mkdir -p "$CR_PRODUCT"
		sed -i "s/fkv/$zver_installer/g" "$CR_OUTZIP/META-INF/com/google/android/update-binary"
		(cd "$CR_OUTZIP" && zip -r "$CR_PRODUCT/$zver.zip" *)
		sizdz=$(du -k "$CR_PRODUCT/$zver.zip" | cut -f1)
		echo " "
		echo "----------------------------------------------"
		echo "$CR_NAME kernel build finished."
		echo "Compiled Package Size = $sizdz Kb"
		echo "$CR_PRODUCT/$zver.zip Ready"
		echo "----------------------------------------------"
	fi
}

# Main Entry
[ -t 1 ] && clear
echo "----------------------------------------------"
echo "$CR_NAME $CR_VERSION Build Script by @kapilxda"
echo "Compiler: Google Clang 20.0.0-r547379 | SELinux: $CR_SELINUX_LABEL | Root: SukiSU Nova + SUSFS"

if [ "$1" = "-d" ]; then
	BUILD_DEBUG
fi

# Non-Interactive CI Mode (GitHub Actions)
if [ "$GITHUB_ACTIONS" = "true" ] || [ "$CI" = "true" ]; then
	CR_TARGET=${CR_TARGET:-$DEFAULT_TARGET}
	CR_CLEAN=${CR_CLEAN:-$DEFAULT_CLEAN}
	echo "CI Mode Detected | Target: $CR_TARGET | Clean: $CR_CLEAN"
	echo "----------------------------------------------"
else
	echo ""
	echo "1) starlte  (Galaxy S9 INTL - G960F)"
	echo "2) star2lte (Galaxy S9+ INTL - G965F) [Default]"
	echo "3) crownlte (Galaxy Note9 INTL - N960F)"
	echo ""
	echo "4) Build Flashable ZIP for all International devices"
	echo ""
	echo "5) Abort"
	echo "----------------------------------------------"
	read -p "Please select your build target (1-5) > " CR_TARGET
	echo "----------------------------------------------"

	if [ "$CR_TARGET" = "5" ]; then
		echo "Build Aborted"
		exit 0
	fi

	echo " "
	read -p "Clean Builds? (y/n) > " CR_CLEAN
	echo " "
fi

# Validate options
if ! [[ "$CR_TARGET" =~ ^[1-4]$ ]]; then
	CR_TARGET=$DEFAULT_TARGET
	echo " No valid target selected, defaulting to star2lte (Galaxy S9+)"
fi

if ! [[ "$CR_CLEAN" =~ ^[yYnN]$ ]]; then
	CR_CLEAN=$DEFAULT_CLEAN
fi

# Call functions
if [ "$CR_TARGET" = "4" ]; then
	BUILD_ALL
else
	BUILD
fi
