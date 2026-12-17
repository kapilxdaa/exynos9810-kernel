#!/usr/bin/env bash
#
# Apollo Build Script V3.5
# CI trigger: run validated universal ZIP packaging after workflow validation fix.
# For Exynos9810
# Forked from Exynos8890 Script
# Coded by AnanJaser1211 @ 2019-2022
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
# Fail pipeline errors and explicitly stop on failed kernel build commands.
set -o pipefail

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
# Presistant A.I.K Location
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
CR_VERSION=V1.16
CR_NAME=DS-ACK
# Thread count
CR_JOBS=$(nproc --all)
# Target Android version
CR_ANDROID=q
CR_PLATFORM=13.0.0
# Use India Standard Time for build dates and kernel compile timestamp.
export TZ=Asia/Kolkata
export KBUILD_BUILD_TIMESTAMP="$(date)"
# Current Date (DD.MM.YYYY format, IST)
CR_DATE=$(date +%d.%m.%Y)
CR_KERNEL_DATE=$(date +%d.%m.%Y)
CR_RUN_TAG="#${GITHUB_RUN_NUMBER:-local}"
# KernelSU-Next: legacy branch pinned to b933b1f7 (v3.4.2 + Linux 4.9 backports)
CR_KSU_PIN=b933b1f728116a456fbebf27b6a8772a640cdf23
CR_KSU_TAG=v3.4.2
CR_KSU_PATCH=$CR_DIR/patches/kernelsu-next-v3.4.2-exynos9810.patch
export ANDROID_MAJOR_VERSION=$CR_ANDROID
export PLATFORM_VERSION=$CR_PLATFORM
export ARCH="$CR_ARCH"
export SUBARCH="$CR_ARCH"
##########################################
# Device specific Variables [SM-G960F]
CR_CONFIG_G960=starlte_defconfig
CR_VARIANT_G960F=G960F
# Device specific Variables [SM-G965F]
CR_CONFIG_G965=star2lte_defconfig
CR_VARIANT_G965F=G965F
# Device specific Variables [SM-N960F]
CR_CONFIG_N960=crownlte_defconfig
CR_VARIANT_N960F=N960F
# Common configs
CR_CONFIG_9810=exynos9810_defconfig
CR_CONFIG_SPLIT=NULL
CR_CONFIG_APOLLO=apollo_defconfig
CR_CONFIG_INTL=eur_defconfig
CR_SELINUX="2"
CR_KSU="y"
CR_CLEAN="n"
CR_ALL_MODE="n"
# Default Compilation
DEFAULT_TARGET=3   # crownlte
DEFAULT_COMPILER=4 # clang20 (r547379)
DEFAULT_SELINUX=2  # enforce
DEFAULT_KSU=y      # enabled
DEFAULT_CLEAN=n    # dirty
#####################################################

# Compiler Selection (Always Google Clang 20.0.0-r547379)
BUILD_COMPILER()
{
CR_COMPILER="4"
CR_CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/main/clang-r547379.tar.gz
CR_CLANG=$CR_TC/clang-20.0.0-r547379

if [ ! -d "$CR_CLANG/bin" ] || [ ! -d "$CR_CLANG/lib" ]; then
	echo " "
	echo " $CR_CLANG compiler is missing"
	echo " "
	echo " "
	read -p "Download Toolchain ? (y/n) > " TC_DL
	if [ $TC_DL = "y" ]; then
		echo "Checking URL validity..."
		URL=$CR_CLANG_URL
		if curl --output /dev/null --silent --head --fail "$URL"; then
			echo "URL exists: $URL"
			echo "Downloading $CR_CLANG"
			mkdir -p "$CR_TC"
			rm -rf "$CR_CLANG"
			mkdir -p "$CR_CLANG"
			if ! curl -fL --retry 3 "$URL" | tar -xzf - -C "$CR_CLANG"; then
				echo "Download failed or was incomplete"
				echo "Setup Compiler and try again"
				exit 1;
			fi
			echo "Compiler Downloaded."
		else
			echo "Invalid URL: $URL"
			exit 1;
		fi
	else
		echo " Aborting "
		echo " Setup Compiler and try again"
		exit 1;
	fi
fi

# Clang Features (18 and higher)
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
kernel_make() {
  if command -v ccache >/dev/null 2>&1; then
    make ARCH=arm64 CC="ccache clang" "$@"
  else
    make ARCH=arm64 CC=clang "$@"
  fi
}
CR_COMPILER_ARG="$CR_CLANG"
CR_COMPILER_DISPLAY="Google Clang 20.0.0 (R547379)"
}

# Clean-up Function

BUILD_CLEAN()
{
if [[ "$CR_CLEAN" =~ ^[yY]$ ]]; then
     kernel_make clean && kernel_make mrproper
     rm -r -f $CR_DTB
     rm -r -f $CR_KERNEL
     rm -rf $CR_DTS/.*.tmp
     rm -rf $CR_DTS/.*.cmd
     rm -rf $CR_DTS/*.dtb
     rm -rf $CR_DIR/.config
     rm -rf $CR_OUT/*.img
     rm -rf $CR_OUT/*.zip
else
     rm -r -f $CR_DTB
     rm -r -f $CR_KERNEL
     rm -rf $CR_DTS/.*.tmp
     rm -rf $CR_DTS/.*.cmd
     rm -rf $CR_DTS/*.dtb
     rm -rf $CR_DIR/.config
     rm -rf $CR_DIR/.version
fi
}

# Kernel Name Function

BUILD_IMAGE_NAME()
{
	CR_IMAGE_NAME=$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_KERNEL_DATE
	zver=$CR_NAME-$CR_VERSION-$CR_DATE
}

# Detect SUSFS availability and effective configuration.
DETECT_SUSFS_STATUS()
{
	CR_SUSFS_VERSION=""
	CR_SUSFS_STATUS="No"

	if [ ! -f "$CR_DIR/include/linux/susfs.h" ] ||
	   [ ! -f "$CR_DIR/include/linux/susfs_def.h" ] ||
	   [ ! -f "$CR_DIR/fs/susfs.c" ]; then
		return
	fi

	CR_SUSFS_VERSION=$(sed -n 's/^#define SUSFS_VERSION "\([^"]*\)".*/\1/p' "$CR_DIR/include/linux/susfs.h" | head -n 1)
	if [ -z "$CR_SUSFS_VERSION" ]; then
		return
	fi

	if ! [[ "$CR_KSU" =~ ^[yY]$ ]]; then
		CR_SUSFS_STATUS="Disabled"
		return
	fi

	# Check SUSFS build integration, not tmp_defconfig: the SUSFS option is
	# appended below, so checking tmp_defconfig here always reports Disabled.
	if ! grep -Fq 'obj-$(CONFIG_KSU_SUSFS) += susfs.o' "$CR_DIR/fs/Makefile" ||
	   ! grep -Fq '+config KSU_SUSFS' "$CR_KSU_PATCH"; then
		echo "ERROR: SUSFS source/Kconfig integration is incomplete."
		CR_SUSFS_STATUS="Disabled"
		return
	fi

	CR_SUSFS_STATUS="Yes"
}



# Build options
BUILD_OPTIONS()
{
	if [ -d "KernelSU-Next/.git" ] || [ -f "KernelSU-Next/.git" ]; then
		KSU_GIT_COUNT=$(git -C KernelSU-Next rev-list --count HEAD 2>/dev/null)
		KSU_GIT_TAG=$(git -C KernelSU-Next describe --tags --abbrev=0 2>/dev/null)
		KSU_OFFSET=$(grep -oP '(?<=expr 30000 \+ \$\(KSU_GIT_VERSION\) \+ )[0-9]+' drivers/kernelsu/Kbuild 2>/dev/null || echo 119)
		if [ -n "$KSU_VERSION_OVERRIDE" ]; then
			KSU_VERSION=$KSU_VERSION_OVERRIDE
		elif [ -n "$KSU_GIT_COUNT" ]; then
			KSU_VERSION=$((30000 + KSU_GIT_COUNT + ${KSU_OFFSET:-119}))
		fi
		if [ -n "$KSU_VERSION_TAG_OVERRIDE" ]; then
			KSU_GIT_TAG=$KSU_VERSION_TAG_OVERRIDE
		fi
	fi
	echo "----------------------------------------------"
	echo " Apollo Kernel Build Options "
	echo " "
	printf " %-23s - %s\n" "Kernel" "$CR_IMAGE_NAME"
	printf " %-23s - %s\n" "Device" "$CR_VARIANT"
	printf " %-23s - %s\n" "Compiler" "$CR_COMPILER_DISPLAY"
	if [[ "$CR_CLEAN" =~ ^[yY]$ ]]; then
		printf " %-23s - %s\n" "Env" "Clean Build"
	else
		printf " %-23s - %s\n" "Env" "Dirty Build"
	fi
	if [ $CR_SELINUX = "1" ]; then
		printf " %-23s - %s\n" "SELinux" "Permissive"
	else
		printf " %-23s - %s\n" "SELinux" "Enforcing"
	fi
	if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
		if [ -n "$KSU_VERSION" ]; then
		printf " %-23s - %s\n" "KernelSU-Next Version" "$KSU_GIT_TAG ($KSU_VERSION)"
		else
		printf " %-23s - %s\n" "KernelSU-Next" "Enabled"
		fi
	else
		printf " %-23s - %s\n" "KernelSU-Next" "Disabled"
	fi
	case "$CR_SUSFS_STATUS" in
	  Yes)      printf " %-23s - %s\n" "SUSFS Version" "$CR_SUSFS_VERSION" ;;
	  Disabled) printf " %-23s - %s\n" "SUSFS" "Disabled" ;;
	  *)        printf " %-23s - %s\n" "SUSFS" "No" ;;
	esac
}

# Config Generation Function

BUILD_GENERATE_CONFIG()
{
  echo "----------------------------------------------"
  echo " Generating defconfig for $CR_VARIANT"
  echo " "
  BUILD_CLEAN
  if [ -e $CR_DEFCONFIG/tmp_defconfig ]; then
    echo " Clean-up old config "
    rm -rf $CR_DEFCONFIG/tmp_defconfig
  fi
  echo " Base	- $CR_CONFIG "
  cp -f "$CR_DEFCONFIG/$CR_CONFIG" "$CR_DEFCONFIG/tmp_defconfig" || exit 1
  if [ $CR_CONFIG_SPLIT = NULL ]; then
    echo " No split config support! "
  else
    echo " Device - $CR_CONFIG_SPLIT "
    cat "$CR_DEFCONFIG/$CR_CONFIG_SPLIT" >> "$CR_DEFCONFIG/tmp_defconfig" || {
      echo "ERROR: Split defconfig not found or unreadable: $CR_CONFIG_SPLIT"
      exit 1
    }
  fi
  echo " Region	- $CR_CONFIG_REGION "
  cat "$CR_DEFCONFIG/$CR_CONFIG_REGION" >> "$CR_DEFCONFIG/tmp_defconfig" || {
    echo "ERROR: Region defconfig not found or unreadable: $CR_CONFIG_REGION"
    exit 1
  }
  echo " Apollo	- $CR_CONFIG_APOLLO "
  cat "$CR_DEFCONFIG/$CR_CONFIG_APOLLO" >> "$CR_DEFCONFIG/tmp_defconfig" || {
    echo "ERROR: Apollo defconfig not found or unreadable: $CR_CONFIG_APOLLO"
    exit 1
  }
  if [ $CR_SELINUX = "1" ]; then
    echo " Building SELinux Permissive Kernel"
    echo "CONFIG_ALWAYS_PERMISSIVE=y" >> $CR_DEFCONFIG/tmp_defconfig
    zver=$zver-Permissive
  else
    echo " Building SELinux Enforced Kernel"
  fi
  DETECT_SUSFS_STATUS
  if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
    export KSU_MANUAL_HOOK=y
    export CONFIG_KSU_MANUAL_HOOK=y
    export KSU_VERSION_TAG_OVERRIDE="$CR_KSU_TAG"
    export KSU_VERSION_OVERRIDE=33355
    echo " Building KernelSU"
    if [ "$(git -C "$CR_DIR/KernelSU-Next" rev-parse HEAD 2>/dev/null)" != "$CR_KSU_PIN" ]; then
      echo " KernelSU-Next must be at $CR_KSU_PIN (git submodule update --init)"
      exit 1
    fi
    if git -C "$CR_DIR/KernelSU-Next" apply --reverse --check "$CR_KSU_PATCH" 2>/dev/null; then
      echo " KernelSU-Next 4.9 patch already applied"
    else
      git -C "$CR_DIR/KernelSU-Next" apply --check "$CR_KSU_PATCH" || exit 1
      git -C "$CR_DIR/KernelSU-Next" apply "$CR_KSU_PATCH" || exit 1
    fi
    echo "CONFIG_KSU=y" >> "$CR_DEFCONFIG/tmp_defconfig"
    echo "CONFIG_KSU_MANUAL_HOOK=y" >> "$CR_DEFCONFIG/tmp_defconfig"
    CR_IMAGE_NAME=$CR_IMAGE_NAME-KSU
    zver=$zver-KernelSU
    if [ "$CR_SUSFS_STATUS" = "Yes" ]; then
      echo "CONFIG_KSU_SUSFS=y" >> "$CR_DEFCONFIG/tmp_defconfig"
      CR_IMAGE_NAME=$CR_IMAGE_NAME-SUSFS
      zver=$zver-Susfs
    else
      echo "# CONFIG_KSU_SUSFS is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
    fi
  else
    unset KSU_MANUAL_HOOK CONFIG_KSU_MANUAL_HOOK
    unset KSU_VERSION_TAG_OVERRIDE KSU_VERSION_OVERRIDE
    echo "# CONFIG_KSU is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
    echo "# CONFIG_KSU_SUSFS is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
    CR_SUSFS_STATUS="Disabled"
    zver=$zver-No-Root
  fi
  if [ "$CR_SELINUX" = "1" ]; then
    CR_SELINUX_SUFFIX="Permissive"
  else
    CR_SELINUX_SUFFIX="Enforcing"
  fi
  if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
    if [ "$CR_SUSFS_STATUS" = "Yes" ]; then
      CR_IMG_FILE_NAME="$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_DATE-KSU-SUSFS-$CR_SELINUX_SUFFIX-$CR_RUN_TAG.img"
    else
      CR_IMG_FILE_NAME="$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_DATE-KSU-$CR_SELINUX_SUFFIX-$CR_RUN_TAG.img"
    fi
  else
    CR_IMG_FILE_NAME="$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_DATE-$CR_SELINUX_SUFFIX-$CR_RUN_TAG.img"
  fi
  echo " $CR_VARIANT config generated "
  echo " "
  CR_CONFIG=tmp_defconfig
}

# Kernel information Function
BUILD_OUT()
{
	if [ -d "KernelSU-Next/.git" ] || [ -f "KernelSU-Next/.git" ]; then
		KSU_GIT_COUNT=$(git -C KernelSU-Next rev-list --count HEAD 2>/dev/null)
		KSU_GIT_TAG=$(git -C KernelSU-Next describe --tags --abbrev=0 2>/dev/null)
		KSU_OFFSET=$(grep -oP '(?<=expr 30000 \+ \$\(KSU_GIT_VERSION\) \+ )[0-9]+' drivers/kernelsu/Kbuild 2>/dev/null || echo 119)
		if [ -n "$KSU_VERSION_OVERRIDE" ]; then
			KSU_VERSION=$KSU_VERSION_OVERRIDE
		elif [ -n "$KSU_GIT_COUNT" ]; then
			KSU_VERSION=$((30000 + KSU_GIT_COUNT + ${KSU_OFFSET:-119}))
		fi
		if [ -n "$KSU_VERSION_TAG_OVERRIDE" ]; then
			KSU_GIT_TAG=$KSU_VERSION_TAG_OVERRIDE
		fi
	fi
  echo "----------------------------------------------"
  printf " %-15s - %s\n" "Kernel" "$CR_IMAGE_NAME"
  printf " %-15s - %s\n" "Device" "$CR_VARIANT"
  printf " %-15s - %s\n" "Compiler" "$CR_COMPILER_DISPLAY"
	if [[ "$CR_CLEAN" =~ ^[yY]$ ]]; then
		printf " %-15s - %s\n" "Env" "Clean Build"
	else
		printf " %-15s - %s\n" "Env" "Dirty Build"
	fi
	if [ $CR_SELINUX = "1" ]; then
		printf " %-15s - %s\n" "SELinux" "Permissive"
	else
		printf " %-15s - %s\n" "SELinux" "Enforcing"
	fi
  if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
    if [ -n "$KSU_VERSION" ]; then
      printf " %-23s - %s\n" "KernelSU-Next Version" "$KSU_GIT_TAG ($KSU_VERSION)"
    else
      printf " %-23s - %s\n" "KernelSU-Next" "Enabled"
    fi
  else
    printf " %-23s - %s\n" "KernelSU-Next" "Disabled"
  fi
  case "$CR_SUSFS_STATUS" in
    Yes)      printf " %-23s - %s\n" "SUSFS Version" "$CR_SUSFS_VERSION" ;;
    Disabled) printf " %-23s - %s\n" "SUSFS" "Disabled" ;;
    *)        printf " %-23s - %s\n" "SUSFS" "No" ;;
  esac
  echo "$CR_VARIANT kernel build finished."
  echo "Compiled DTB Size = $sizdT Kb"
  echo "Kernel Image Size = $sizT Kb"
  echo "Boot Image   Size = $sizkT Kb"
  echo "$CR_PRODUCT/$CR_IMG_FILE_NAME Ready"
  echo "----------------------------------------------"
}

# Kernel Compile Function
BUILD_ZIMAGE()
{
	echo "----------------------------------------------"
	echo " "
	echo "Building zImage for $CR_VARIANT"
	# Keep the About Phone kernel version separate from build-option and package names.
	CR_KERNEL_VERSION_NAME="$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_KERNEL_DATE"
	if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
		CR_KERNEL_VERSION_NAME="$CR_KERNEL_VERSION_NAME-KSU"
	fi
	if [ "$CR_SELINUX" = "1" ]; then
		CR_KERNEL_VERSION_NAME="$CR_KERNEL_VERSION_NAME-Permissive"
	fi
	export LOCALVERSION=-$CR_KERNEL_VERSION_NAME
	echo "Make $CR_CONFIG"
	kernel_make "$CR_CONFIG" || { echo "Defconfig generation failed"; exit 1; }

	# Validate the resolved Kconfig, so we never label/package a non-SUSFS kernel
	# as KSU-SUSFS even if the source files are present.
	if [[ "$CR_KSU" =~ ^[yY]$ && "$CR_SUSFS_STATUS" = "Yes" ]]; then
		if ! grep -qx 'CONFIG_KSU_SUSFS=y' "$CR_DIR/.config"; then
			echo "ERROR: SUSFS was requested but CONFIG_KSU_SUSFS is not enabled in .config."
			echo "Check KernelSU-Next Kconfig integration and SUSFS dependencies."
			exit 1
		fi
	else
		if grep -qx 'CONFIG_KSU_SUSFS=y' "$CR_DIR/.config"; then
			echo "ERROR: Unexpected SUSFS configuration while SUSFS is disabled."
			exit 1
		fi
	fi

	echo "Make Kernel with $CR_COMPILER_ARG"
	kernel_make CONFIG_DEBUG_SECTION_MISMATCH=y -j"$CR_JOBS" || { echo "Kernel compilation failed"; exit 1; }
	if [ ! -e $CR_KERNEL ]; then
	echo "Image Failed to Compile"
	echo " Abort "
	exit 1;
	fi
	du -k "$CR_KERNEL" | cut -f1 >sizT
	sizT=$(head -n 1 sizT)
	rm -rf sizT
	echo " "
	echo "----------------------------------------------"
}

# Device-Tree compile Function
BUILD_DTB()
{
	echo "----------------------------------------------"
	echo " "
	echo "Checking DTB for $CR_VARIANT"
	if [ ! -e $CR_DTB ]; then
        echo "DTB Failed to Compile"
        echo " Abort "
        exit 1;
	else
        echo "DTB Compiled at $CR_DTB"
	fi
	rm -rf $CR_DTS/.*.tmp
	rm -rf $CR_DTS/.*.cmd
	rm -rf $CR_DTS/*.dtb
	du -k "$CR_DTB" | cut -f1 >sizdT
	sizdT=$(head -n 1 sizdT)
	rm -rf sizdT
	echo " "
	echo "----------------------------------------------"
}

# Ramdisk Function
PACK_BOOT_IMG()
{
	echo "----------------------------------------------"
	echo " "
	echo "Building Boot.img for $CR_VARIANT"
	cp -rf $CR_RAMDISK/* $CR_AIK
	mv $CR_KERNEL $CR_AIK/split_img/boot.img-zImage
	mv $CR_DTB $CR_AIK/split_img/boot.img-dtb
	$CR_AIK/repackimg.sh || { echo "ERROR: AIK repacking failed for $CR_VARIANT."; exit 1; }
	if [ ! -e $CR_AIK/image-new.img ]; then
        echo "Boot Image Failed to pack"
        echo " Abort "
        exit 1;
	fi
	if [ ! -e $CR_PRODUCT ]; then
        mkdir -p $CR_PRODUCT
	fi
	cp $CR_AIK/image-new.img "$CR_PRODUCT/$CR_IMG_FILE_NAME"
	if [ ! -e $CR_OUT ]; then
        mkdir -p $CR_OUT
	fi
	mv $CR_AIK/image-new.img "$CR_OUT/$CR_IMG_FILE_NAME"
	du -k "$CR_OUT/$CR_IMG_FILE_NAME" | cut -f1 >sizkT
	sizkT=$(head -n 1 sizkT)
	rm -rf sizkT
	echo " "
	$CR_AIK/cleanup.sh
	BUILD_CLEAN
}

# Single Target Build Function
BUILD()
{
	if [ "$CR_TARGET" = "1" ]; then
		echo " Galaxy S9 INTL (G960F)"
		CR_CONFIG_SPLIT=$CR_CONFIG_G960
		CR_CONFIG_REGION=$CR_CONFIG_INTL
		CR_VARIANT=$CR_VARIANT_G960F
		export "CONFIG_MACH_EXYNOS9810_STARLTE_EUR_OPEN=y"
	fi
	if [ "$CR_TARGET" = "2" ]; then
		echo " Galaxy S9+ INTL (G965F)"
		CR_CONFIG_SPLIT=$CR_CONFIG_G965
		CR_CONFIG_REGION=$CR_CONFIG_INTL
		CR_VARIANT=$CR_VARIANT_G965F
		export "CONFIG_MACH_EXYNOS9810_STAR2LTE_EUR_OPEN=y"
	fi
	if [ "$CR_TARGET" = "3" ]; then
		echo " Galaxy Note9 INTL (N960F)"
		CR_CONFIG_SPLIT=$CR_CONFIG_N960
		CR_CONFIG_REGION=$CR_CONFIG_INTL
		CR_VARIANT=$CR_VARIANT_N960F
		export "CONFIG_MACH_EXYNOS9810_CROWNLTE_EUR_OPEN=y"
	fi
	CR_CONFIG=$CR_CONFIG_9810
	BUILD_COMPILER
	BUILD_CLEAN
	BUILD_IMAGE_NAME
	BUILD_GENERATE_CONFIG
	BUILD_OPTIONS
	BUILD_ZIMAGE
	BUILD_DTB
	if [ "$CR_MKZIP" = "y" ]; then
		PACK_KERNEL_ZIP
	else
		PACK_BOOT_IMG
		BUILD_OUT
	fi
}

# Multi-Target Build Function (G960F, G965F, N960F)
BUILD_ALL(){
# All-device ZIPs are always SELinux Enforcing, regardless of caller/workflow input.
CR_SELINUX=2
CR_ALL_MODE="y"
CR_MKZIP="y"
echo "----------------------------------------------"
echo " SELinux mode forced to Enforcing for all-device ZIP build "
echo " Compiling all 3 supported F targets "
CR_TARGET=1
BUILD
export -n "CONFIG_MACH_EXYNOS9810_STARLTE_EUR_OPEN"
CR_TARGET=2
BUILD
export -n "CONFIG_MACH_EXYNOS9810_STAR2LTE_EUR_OPEN"
CR_TARGET=3
BUILD
export -n "CONFIG_MACH_EXYNOS9810_CROWNLTE_EUR_OPEN"
}

# Preconfigured Debug build
BUILD_DEBUG(){
echo "----------------------------------------------"
echo " DEBUG : Debug build initiated "
CR_TARGET=3
CR_COMPILER=4
CR_SELINUX=2
CR_KSU="y"
CR_CLEAN="n"
CR_MKZIP="n"
echo " DEBUG : Set Build options "
echo " DEBUG : Variant  : $CR_VARIANT_N960F"
echo " DEBUG : Compiler : Google Clang 20.0.0-r547379"
echo " DEBUG : Selinux  : $CR_SELINUX Enforcing"
echo " DEBUG : Clean    : $CR_CLEAN"
echo "----------------------------------------------"
BUILD
echo "----------------------------------------------"
echo " DEBUG : build completed "
echo "----------------------------------------------"
exit 0;
}

# Automated GitHub Release Function: enforcing-only universal ZIPs.
BUILD_GITHUB_RELEASE(){
echo "----------------------------------------------"
echo " Initiating Automated GitHub Release Build "
echo " This will compile 6 kernels and create 2 universal ZIPs."
echo " Each ZIP contains G960F, G965F, and N960F."
echo " One normal ZIP has no root (no KernelSU-Next and no SUSFS)."
echo " One rooted ZIP includes KernelSU-Next and SUSFS."
echo " All release ZIPs are SELinux Enforcing."
echo "----------------------------------------------"

CR_MKZIP="y"
# Allow the Universal Workflow to apply its Clean Build selection to both packages.
# Local/manual runs retain the existing Dirty Build default unless explicitly overridden.
CR_CLEAN="${APOLLO_CLEAN_BUILD:-n}"
if ! [[ "$CR_CLEAN" =~ ^[yY]$ ]]; then
  CR_CLEAN="n"
fi
mkdir -p "$CR_PRODUCT"

echo "=== [0/4] Initial Workspace Cleanup ==="
rm -rf "$CR_DTB" "$CR_KERNEL" "$CR_DIR/.config" "$CR_DIR/.version" "$CR_OUTZIP" "$CR_DIR/out/"
rm -rf "$CR_DTS/".*.tmp "$CR_DTS/".*.cmd "$CR_DTS"/*.dtb
echo " Cleanup done."
echo "----------------------------------------------"

echo "=== [1/2] Building Normal Enforcing package (no root) ==="
CR_KSU="n"
CR_SELINUX=2
CR_RELEASE_ZIP_NAME="$CR_NAME-$CR_VERSION-$CR_DATE-Enforcing"
BUILD_ALL
unset CR_RELEASE_ZIP_NAME

echo "=== [2/2] Building KernelSU + SUSFS Enforcing package ==="
CR_KSU="y"
CR_SELINUX=2
CR_RELEASE_ZIP_NAME="$CR_NAME-$CR_VERSION-$CR_DATE-KSU-SUSFS-Enforcing"
BUILD_ALL
unset CR_RELEASE_ZIP_NAME

echo "----------------------------------------------"
echo " GitHub Release Builds Completed Successfully!"
echo " Created release ZIPs:"
echo " $CR_PRODUCT/$CR_NAME-$CR_VERSION-$CR_DATE-Enforcing.zip"
echo " $CR_PRODUCT/$CR_NAME-$CR_VERSION-$CR_DATE-KSU-SUSFS-Enforcing.zip"
echo "----------------------------------------------"
exit 0
}

# Pack G960F, G965F, and N960F AIK images into Universal ZIP
PACK_KERNEL_ZIP() {
echo "----------------------------------------------"
echo " Packing ZIP "

# Variables
CR_BASE_KERNEL=$CR_OUTZIP/floyd/G960F-kernel
CR_BASE_DTB=$CR_OUTZIP/floyd/G960F-dtb

# GitHub Actions installs bsdiff as a build dependency; fail fast if unavailable.
if ! command -v bsdiff >/dev/null 2>&1 || ! command -v bspatch >/dev/null 2>&1; then
	echo "ERROR: Host bsdiff/bspatch is required for ZIP packaging."
	exit 1
fi

# Initalize with base image (Starlte)
if [ "$CR_TARGET" = "1" ]; then # Initialize the source-format package once.
        mkdir -p "$CR_OUT" "$CR_PRODUCT"
	echo " "
	echo " Kernel Zip Packager "
	echo " Base Target "
	echo " Clean Out directory "
	echo " "
	rm -rf $CR_OUTZIP
	cp -r $CR_ZIP $CR_OUTZIP
	# Keep the bundled ARM64 patch applier named bsdiff, as in working build #27.
	# The packaged ARM64 bsdiff binary applies patches; host bsdiff above creates them.
	if [ -f "$CR_OUTZIP/floyd/tools/bsdiff" ]; then
		chmod 755 "$CR_OUTZIP/floyd/tools/bsdiff"
	fi
	if [ ! -x "$CR_OUTZIP/floyd/tools/bsdiff" ]; then
		echo "ERROR: ARM64 bsdiff patch utility is missing from kernelzip package."
		exit 1
	fi
	echo " "
	echo " Copying $CR_BASE_KERNEL "
	echo " Copying $CR_BASE_DTB "
	echo " "
	if [ ! -e $CR_KERNEL ] || [ ! -e $CR_DTB ]; then
        exit 1;
        echo " Kernel not found!"
        echo " Abort "
	else
        cp $CR_KERNEL $CR_BASE_KERNEL
        cp $CR_DTB $CR_BASE_DTB
	fi
	# Set kernel version
fi
if [ ! "$CR_TARGET" = "1" ]; then # Generate patch files for non starlte kernels
	echo " "
	echo " Kernel Zip Packager "
	echo " "
	echo " Generating Patch kernel for $CR_VARIANT "
	echo " "
	if [ ! -e $CR_KERNEL ] || [ ! -e $CR_DTB ]; then
        echo " Kernel not found! "
        echo " Abort "
        exit 1;
	else
		bsdiff "$CR_BASE_KERNEL" "$CR_KERNEL" "$CR_OUTZIP/floyd/$CR_VARIANT-kernel" || {
			echo "ERROR: Failed to generate $CR_VARIANT kernel patch."
			exit 1
		}
		[ -s "$CR_OUTZIP/floyd/$CR_VARIANT-kernel" ] || {
			echo "ERROR: $CR_VARIANT kernel patch is empty."
			exit 1
		}
		bsdiff "$CR_BASE_DTB" "$CR_DTB" "$CR_OUTZIP/floyd/$CR_VARIANT-dtb" || {
			echo "ERROR: Failed to generate $CR_VARIANT DTB patch."
			exit 1
		}
		[ -s "$CR_OUTZIP/floyd/$CR_VARIANT-dtb" ] || {
			echo "ERROR: $CR_VARIANT DTB patch is empty."
			exit 1
		}

		# Verify both generated patches reconstruct the exact device outputs.
		verify_kernel="$CR_OUTZIP/floyd/.${CR_VARIANT}-kernel.verify"
		verify_dtb="$CR_OUTZIP/floyd/.${CR_VARIANT}-dtb.verify"
		if ! bspatch "$CR_BASE_KERNEL" "$verify_kernel" "$CR_OUTZIP/floyd/$CR_VARIANT-kernel" ||
		   ! cmp -s "$CR_KERNEL" "$verify_kernel"; then
			rm -f "$verify_kernel" "$verify_dtb"
			echo "ERROR: $CR_VARIANT kernel patch verification failed."
			exit 1
		fi
		if ! bspatch "$CR_BASE_DTB" "$verify_dtb" "$CR_OUTZIP/floyd/$CR_VARIANT-dtb" ||
		   ! cmp -s "$CR_DTB" "$verify_dtb"; then
			rm -f "$verify_kernel" "$verify_dtb"
			echo "ERROR: $CR_VARIANT DTB patch verification failed."
			exit 1
		fi
		rm -f "$verify_kernel" "$verify_dtb"
	fi
fi
if [ "$CR_TARGET" = "3" ]; then # Final kernel build
	echo " Generating ZIP Package for $CR_NAME-$CR_VERSION-$CR_DATE"

	# Generate installer metadata from the versions used by this kernel build.
	ANDROID_DISPLAY_VERSION="A16 ONEUI 8"
	if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
		KSU_DISPLAY_VERSION="${CR_KSU_TAG:-Unknown}"
		SUSFS_DISPLAY_VERSION=$(sed -n 's/^#define SUSFS_VERSION "\([^"]*\)".*/\1/p' "$CR_DIR/include/linux/susfs.h" | head -n 1)
		if [ -z "$SUSFS_DISPLAY_VERSION" ] || [ "$CR_SUSFS_STATUS" != "Yes" ]; then
			echo "ERROR: KernelSU release requires an enabled SUSFS version."
			exit 1
		fi
	else
		KSU_DISPLAY_VERSION="Disabled"
		SUSFS_DISPLAY_VERSION="Disabled"
	fi
	mkdir -p "$CR_OUTZIP/floyd"
	cat > "$CR_OUTZIP/floyd/installer-info" <<EOF
KERNEL_VERSION=$CR_VERSION
KSU_VERSION=$KSU_DISPLAY_VERSION
SUSFS_VERSION=$SUSFS_DISPLAY_VERSION
ANDROID_VERSION=$ANDROID_DISPLAY_VERSION
EOF

	# Validate the original Apollo flashable-ZIP layout before packaging.
	for required in \
		"LICENSE" \
		"META-INF/com/google/android/update-binary" \
		"META-INF/com/google/android/updater-script" \
		"floyd/tools/bsdiff" \
		"floyd/tools/busybox" \
		"floyd/tools/magiskboot" \
		"floyd/G960F-kernel" \
		"floyd/G960F-dtb" \
		"floyd/G965F-kernel" \
		"floyd/G965F-dtb" \
		"floyd/N960F-kernel" \
		"floyd/N960F-dtb" \
		"floyd/installer-info"; do
		if [ ! -s "$CR_OUTZIP/$required" ]; then
			echo "ERROR: Required flashable-ZIP file is missing or empty: $required"
			exit 1
		fi
	done
	chmod 755 "$CR_OUTZIP/floyd/tools/bsdiff" "$CR_OUTZIP/floyd/tools/busybox" "$CR_OUTZIP/floyd/tools/magiskboot"
	sed -i "s/fkv/$zver/g" "$CR_OUTZIP/META-INF/com/google/android/update-binary"
	if [ -n "$CR_RELEASE_ZIP_NAME" ]; then
		CR_PACKAGE_PATH="$CR_PRODUCT/$CR_RELEASE_ZIP_NAME.zip"
	else
		CR_PACKAGE_PATH="$CR_PRODUCT/$zver.zip"
	fi
	rm -f "$CR_PACKAGE_PATH"
	# Keep the ZIP root identical to Apollo/kernelzip: LICENSE, META-INF/, floyd/.
	(cd "$CR_OUTZIP" && zip -r "$CR_PACKAGE_PATH" LICENSE META-INF floyd) || {
		echo "ERROR: Failed to create flashable ZIP package."
		exit 1
	}
	unzip -t "$CR_PACKAGE_PATH" >/dev/null || {
		echo "ERROR: Flashable ZIP integrity test failed."
		exit 1
	}
	du -k "$CR_PACKAGE_PATH" | cut -f1 >sizdz
	sizdz=$(head -n 1 sizdz)
	rm -rf sizdz
	echo " "
	echo "----------------------------------------------"
	echo "$CR_NAME kernel build finished."
	echo "Compiled Package Size = $sizdz Kb"
	echo "$(basename "$CR_PACKAGE_PATH") Ready"
	echo "Press Any key to end the script"
	echo "----------------------------------------------"
fi
}

# Main Menu
clear
echo "----------------------------------------------"
echo "$CR_NAME $CR_VERSION Build Script $CR_DATE"
if [ "$1" = "-d" ]; then
BUILD_DEBUG
fi
echo ""
echo ""
echo "1) starlte (SM-G960F)"
echo "2) star2lte (SM-G965F)"
echo "3) crownlte (SM-N960F)"
echo ""
echo "4) Build ZIP for all 3 F devices (Enforcing only)"
echo "5) Build GitHub Release ZIPs (2 ZIPs: Enforcing, KSU-SUSFS Enforcing)"
echo ""
echo "6) Abort"
echo "----------------------------------------------"
read -p "Please select your build target (1-6) > " CR_TARGET
echo "----------------------------------------------"

if [ "$CR_TARGET" = "6" ]; then
echo "Build Aborted"
exit
fi

if [ "$CR_TARGET" = "5" ]; then
CR_COMPILER=4
BUILD_GITHUB_RELEASE
exit
fi

echo " "
echo "Compiler locked: Google Clang 20.0.0-r547379"
CR_COMPILER=4
echo " "
echo "1) SELinux Permissive "  "2) SELinux Enforcing"
echo " "
read -p "Please select your SElinux mode (1-2) > " CR_SELINUX
echo " "
CR_KSU="y"  # KernelSU is always enabled; no interactive root selection.
echo " "
read -p "Clean Builds? (y/n) > " CR_CLEAN
echo " "

if ! [[ "$CR_TARGET" =~ ^([1-4])$ ]]; then
    CR_TARGET=$DEFAULT_TARGET
    echo " Invalid target, defaulting to crownlte (SM-N960F)"
fi

CR_COMPILER=$DEFAULT_COMPILER

if ! [[ "$CR_SELINUX" =~ ^[1-2]$ ]]; then
    CR_SELINUX=$DEFAULT_SELINUX
fi

if ! [[ "$CR_CLEAN" =~ ^[yYnN]$ ]]; then
    CR_CLEAN=$DEFAULT_CLEAN
fi

if [ "$CR_TARGET" = "4" ]; then
	# BUILD_ALL enforces SELinux Enforcing regardless of the entered selection.
	CR_ALL_MODE="y"
	CR_MKZIP="y"
	BUILD_ALL
else
	CR_ALL_MODE="n"
	CR_MKZIP="n"
	BUILD
fi