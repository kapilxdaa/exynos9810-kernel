#!/bin/bash
#
# Apollo Build Script V3.5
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
# Main Dir
CR_DIR=$(pwd)
# Compiler Dir
CR_TC=${CR_TOOLCHAIN_DIR:-../compiler}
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
# Current Date
CR_DATE=$(date +%d.%m.%Y)
# General init
export KSU_MANUAL_HOOK=y
export CONFIG_KSU_MANUAL_HOOK=y
# KernelSU-Next: legacy branch pinned to b933b1f7 (v3.4.2 + Linux 4.9 backports)
CR_KSU_PIN=b933b1f728116a456fbebf27b6a8772a640cdf23
CR_KSU_TAG=v3.4.2
CR_KSU_PATCH=$CR_DIR/patches/kernelsu-next-v3.4.2-exynos9810.patch
export KSU_VERSION_TAG_OVERRIDE=$CR_KSU_TAG
export KSU_VERSION_OVERRIDE=33355
export ANDROID_MAJOR_VERSION=$CR_ANDROID
export PLATFORM_VERSION=$CR_PLATFORM
export $CR_ARCH
##########################################
# Device specific Variables [SM-G960X]
CR_CONFIG_G960=starlte_defconfig
CR_VARIANT_G960F=G960F
# Device specific Variables [SM-G965X]
CR_CONFIG_G965=star2lte_defconfig
CR_VARIANT_G965F=G965F
# Device specific Variables [SM-N960X]
CR_CONFIG_N960=crownlte_defconfig
CR_VARIANT_N960F=N960F
# Common configs
CR_CONFIG_9810=exynos9810_defconfig
CR_CONFIG_SPLIT=NULL
CR_CONFIG_APOLLO=apollo_defconfig
CR_CONFIG_INTL=eur_defconfig
CR_SELINUX="2"
CR_KSU="n"
CR_CLEAN="n"
# Default Compilation
DEFAULT_TARGET=2   # star2lte (G965F)
DEFAULT_COMPILER=4 # clang20
DEFAULT_SELINUX=2  # enforce
DEFAULT_KSU=y      # enabled
DEFAULT_CLEAN=n    # dirty
#####################################################

# Compiler Selection
BUILD_COMPILER()
{

# Auto download and setup compilers
# For manually adding compiler, add it under
# Apollo/toolchain/clang-custom and select option 7

# Clang Versions and features

if [ $CR_COMPILER = "1" ]; then
CR_CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/llvm-r416183/clang-r416183.tar.gz
CR_CLANG=$CR_TC/clang-12.0.4-r416183
fi
if [ $CR_COMPILER = "2" ]; then
CR_CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/llvm-r450784/clang-r450784b.tar.gz
CR_CLANG=$CR_TC/clang-14.0.4-r450784
fi
if [ $CR_COMPILER = "3" ]; then
CR_CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/llvm-r522817/clang-r522817.tar.gz
CR_CLANG=$CR_TC/clang-18.0.1-r522817
fi
if [ $CR_COMPILER = "4" ]; then
CR_CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/main/clang-r547379.tar.gz
CR_CLANG=$CR_TC/clang-20.0.0-r547379
fi
if [ $CR_COMPILER = "5" ]; then
CR_CLANG_URL=https://github.com/Neutron-Toolchains/clang-build-catalogue/releases/download/05012024/neutron-clang-05012024.tar.zst
CR_CLANG=$CR_TC/neutron-clang-18.0.0
fi
if [ $CR_COMPILER = "6" ]; then
CR_CLANG_URL=https://github.com/Neutron-Toolchains/clang-build-catalogue/releases/download/10032024/neutron-clang-10032024.tar.zst
CR_CLANG=$CR_TC/neutron-clang-19.0.0
fi
if [ $CR_COMPILER = "7" ]; then
CR_CLANG=$CR_TC/neutron-clang-20.0.0
fi
if [ $CR_COMPILER = "8" ]; then
CR_CLANG=$CR_TC/clang-custom
fi

if [ "$CR_COMPILER" != "8" ]; then
  if [ ! -x "$CR_CLANG/bin/clang" ] || [ ! -x "$CR_CLANG/bin/ld.lld" ] || [ ! -x "$CR_CLANG/bin/llvm-ar" ] || [ ! -d "$CR_CLANG/lib" ]; then
    echo "Compiler missing or incomplete: $CR_CLANG"
    if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "CI must restore or provision the compiler before Apollo starts."; return 1; fi
    read -r -p "Download Toolchain? (y/n) > " TC_DL
    [ "$TC_DL" = "y" ] || return 1
    mkdir -p "$CR_TC"
    archive=$(mktemp)
    curl -fL --retry 3 "$CR_CLANG_URL" -o "$archive" || { rm -f "$archive"; return 1; }
    rm -rf "$CR_CLANG"; mkdir -p "$CR_CLANG"
    case "$CR_CLANG_URL" in
      *.tar.gz) tar -xzf "$archive" -C "$CR_CLANG" ;;
      *.tar.zst) tar --use-compress-program=unzstd -xf "$archive" -C "$CR_CLANG" ;;
      *) rm -f "$archive"; echo "Unsupported compiler archive"; return 1 ;;
    esac
    status=$?; rm -f "$archive"; [ "$status" -eq 0 ] || return 1
    if [ "$CR_COMPILER" = "5" ] || [ "$CR_COMPILER" = "6" ]; then
      cd "$CR_CLANG" || return 1
      bash <(curl -fsSL "https://raw.githubusercontent.com/Neutron-Toolchains/antman/main/antman") --patch=glibc || return 1
      cd "$CR_DIR" || return 1
    fi
  fi
else
  [ -x "$CR_CLANG/bin/clang" ] && [ -x "$CR_CLANG/bin/ld.lld" ] || { echo "clang-custom missing or incomplete."; return 1; }
fi
[ -x "$CR_CLANG/bin/clang" ] && [ -x "$CR_CLANG/bin/ld.lld" ] || { echo "Compiler validation failed."; return 1; }
if [ "$CR_COMPILER" = "4" ] && ! "$CR_CLANG/bin/clang" --version | grep -q "clang version 20"; then
  "$CR_CLANG/bin/clang" --version
  echo "Expected Google Clang 20.0.0-r547379."
  return 1
fi

# Clang Features (18 and higher)
if [ $CR_COMPILER -ge 3 ]; then
export CONFIG_THINLTO=y
export CONFIG_UNIFIEDLTO=y
export CONFIG_LLVM_MLGO_REGISTER=y
export CONFIG_LLVM_POLLY=y
export CONFIG_LLVM_DFA_JUMP_THREAD=y
fi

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
	CR_IMAGE_NAME=$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_DATE
	zver=$CR_NAME-$CR_VERSION-$CR_DATE
    
}

# Build options
BUILD_OPTIONS()
{
	# KSU Version
	if [ -d "KernelSU-Next/.git" ] || [ -f "KernelSU-Next/.git" ]; then
		KSU_GIT_COUNT=$(git -C KernelSU-Next rev-list --count HEAD 2>/dev/null)
		KSU_GIT_TAG=$(git -C KernelSU-Next describe --tags --abbrev=0 2>/dev/null)
		KSU_OFFSET=$(grep -oP '(?<=expr 30000 \+ \$\(KSU_GIT_VERSION\) \+ )[0-9]+' drivers/kernelsu/Kbuild 2>/dev/null || echo 119)
		if [ -n "$KSU_GIT_COUNT" ]; then
			KSU_VERSION=$((30000 + KSU_GIT_COUNT + ${KSU_OFFSET:-119}))
		fi
	fi
	echo "----------------------------------------------"
	echo " Apollo Kernel Build Options "
		SUSFS_VERSION=$(grep -oE 'SUSFS_VERSION\s+"[^"]+"' include/linux/susfs.h 2>/dev/null | head -n1 | sed -E 's/.*"(.*)"/\1/')
		[ -z "$SUSFS_VERSION" ] && SUSFS_VERSION="unknown"
	echo " "
	echo " Kernel		- $CR_IMAGE_NAME"
	echo " Device		- $CR_VARIANT"
	echo " Compiler	- $CR_COMPILER_ARG"
	if [[ "$CR_CLEAN" =~ ^[yY]$ ]]; then
		echo " Env		- Clean Build"
	else
		echo " Env		- Dirty Build"
	fi
	if [ $CR_SELINUX = "1" ]; then
		echo " SELinux	- Permissive"
	else
		echo " SELinux	- Enforcing"
	fi
	if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
		if [ -n "$KSU_VERSION" ]; then
		echo " KernelSU	- Version: $KSU_VERSION ($KSU_GIT_TAG)"
		else
		echo " KernelSU	- Enabled"
		fi
	else
		echo " KernelSU	- Disabled"
	fi
	echo " "
}

# Config Generation Function

BUILD_GENERATE_CONFIG()
{
  # Only use for devices that are unified with 2 or more configs
  echo "----------------------------------------------"
  echo " Generating defconfig for $CR_VARIANT"
  echo " "
  # Respect CLEAN build rules
  BUILD_CLEAN
  if [ -e $CR_DEFCONFIG/tmp_defconfig ]; then
    echo " Clean-up old config "
    rm -rf $CR_DEFCONFIG/tmp_defconfig
  fi
  echo " Base	- $CR_CONFIG "
  cp -f $CR_DEFCONFIG/$CR_CONFIG $CR_DEFCONFIG/tmp_defconfig
  # Split-config support for devices with unified defconfigs (Universal + device)
  if [ $CR_CONFIG_SPLIT = NULL ]; then
    echo " No split config support! "
  else
    echo " Device - $CR_CONFIG_SPLIT "
    cat $CR_DEFCONFIG/$CR_CONFIG_SPLIT >> $CR_DEFCONFIG/tmp_defconfig
  fi
  # Regional Config
  echo " Region	- $CR_CONFIG_REGION "
  cat $CR_DEFCONFIG/$CR_CONFIG_REGION >> $CR_DEFCONFIG/tmp_defconfig
  # Apollo Custom defconfig
  echo " Apollo	- $CR_CONFIG_APOLLO "
  cat $CR_DEFCONFIG/$CR_CONFIG_APOLLO >> $CR_DEFCONFIG/tmp_defconfig
  # Selinux Never Enforce all targets
  if [ $CR_SELINUX = "1" ]; then
    echo " Building SELinux Permissive Kernel"
    echo "CONFIG_ALWAYS_PERMISSIVE=y" >> $CR_DEFCONFIG/tmp_defconfig
    CR_IMAGE_NAME=$CR_IMAGE_NAME-Permissive
    zver=$zver-Permissive
  else
    echo " Building SELinux Enforced Kernel"
  fi
  if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
    echo " Building KernelSU"
    if ! grep -Fq '#define SUSFS_VERSION "v2.4.0"' "$CR_DIR/include/linux/susfs.h" || ! grep -Fq 'obj-$(CONFIG_KSU_SUSFS) += susfs.o' "$CR_DIR/fs/Makefile"; then
      echo "SUSFS v2.4.0 source integration is incomplete."
      exit 1
    fi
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
    echo "CONFIG_KSU_SUSFS=y" >> "$CR_DEFCONFIG/tmp_defconfig"
    CR_IMAGE_NAME=$CR_IMAGE_NAME-KSU
    zver=$zver-KernelSU
  else
    echo "# CONFIG_KSU is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
    echo "# CONFIG_KSU_SUSFS is not set" >> "$CR_DEFCONFIG/tmp_defconfig"
  fi
  echo " $CR_VARIANT config generated "
  echo " "
  CR_CONFIG=tmp_defconfig
}

# Kernel information Function
BUILD_OUT()
{
# KSU Version
	if [ -d "KernelSU-Next/.git" ] || [ -f "KernelSU-Next/.git" ]; then
		KSU_GIT_COUNT=$(git -C KernelSU-Next rev-list --count HEAD 2>/dev/null)
		KSU_GIT_TAG=$(git -C KernelSU-Next describe --tags --abbrev=0 2>/dev/null)
		KSU_OFFSET=$(grep -oP '(?<=expr 30000 \+ \$\(KSU_GIT_VERSION\) \+ )[0-9]+' drivers/kernelsu/Kbuild 2>/dev/null || echo 119)
		if [ -n "$KSU_GIT_COUNT" ]; then
			KSU_VERSION=$((30000 + KSU_GIT_COUNT + ${KSU_OFFSET:-119}))
		fi
	fi
  echo "----------------------------------------------"
  echo " Kernel		- $CR_IMAGE_NAME"
  echo " Device		- $CR_VARIANT"
  echo " Compiler	- $CR_COMPILER_ARG"
	if [[ "$CR_CLEAN" =~ ^[yY]$ ]]; then
		echo " Env		- Clean Build"
	else
		echo " Env		- Dirty Build"
	fi
	if [ $CR_SELINUX = "1" ]; then
		echo " SELinux	- Permissive"
	else
		echo " SELinux	- Enforcing"
	fi
  if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
    if [ -n "$KSU_VERSION" ]; then
      echo " KernelSU	- Version: $KSU_VERSION ($KSU_GIT_TAG)"
    else
      echo " KernelSU	- Enabled"
    fi
  else
    echo " KernelSU	- Disabled"
  fi
  echo "----------------------------------------------"
  echo "$CR_VARIANT kernel build finished."
  echo "Compiled DTB Size = $sizdT Kb"
  echo "Kernel Image Size = $sizT Kb"
  echo "Boot Image   Size = $sizkT Kb"
  echo "$CR_PRODUCT/$CR_IMAGE_NAME.img Ready"
  echo "Press Any key to end the script"
  echo "----------------------------------------------"
}

# Kernel Compile Function
BUILD_ZIMAGE()
{
  echo "Building kernel for $CR_VARIANT"
  export LOCALVERSION=-$CR_IMAGE_NAME
  if ! $compile "$CR_CONFIG"; then echo "Defconfig failed for $CR_VARIANT"; exit 1; fi
  if ! $compile -j"$CR_JOBS"; then echo "Kernel compilation failed for $CR_VARIANT"; exit 1; fi
  [ -s "$CR_KERNEL" ] || { echo "Kernel Image missing: $CR_KERNEL"; exit 1; }
  sizT=$(du -k "$CR_KERNEL" | cut -f1)
}

# Device-Tree compile Function
BUILD_DTB()
{
  echo "Checking DTB for $CR_VARIANT"
  [ -s "$CR_DTB" ] || { echo "DTB Failed to Compile: $CR_DTB"; exit 1; }
  rm -rf "$CR_DTS"/.*.tmp "$CR_DTS"/.*.cmd "$CR_DTS"/*.dtb
  sizdT=$(du -k "$CR_DTB" | cut -f1)
}

# Ramdisk Function
PACK_BOOT_IMG()
{
	echo "----------------------------------------------"
	echo " "
	echo "Building Boot.img for $CR_VARIANT"
	# Copy Ramdisk
	cp -rf $CR_RAMDISK/* $CR_AIK
	# Move Compiled kernel and dtb to A.I.K Folder
	mv $CR_KERNEL $CR_AIK/split_img/boot.img-zImage
	mv $CR_DTB $CR_AIK/split_img/boot.img-dtb
	# Create boot.img
	$CR_AIK/repackimg.sh
	if [ ! -s "$CR_AIK/image-new.img" ]; then
        echo "Boot Image Failed to pack"
        exit 1
	fi
	# Remove red warning at boot
	echo -n "SEANDROIDENFORCE" >> $CR_AIK/image-new.img
	# Copy boot.img to Production folder
	if [ ! -e $CR_PRODUCT ]; then
        mkdir $CR_PRODUCT
	fi
	cp $CR_AIK/image-new.img $CR_PRODUCT/$CR_IMAGE_NAME.img
	# Move boot.img to out dir
	if [ ! -e $CR_OUT ]; then
        mkdir $CR_OUT
	fi
	mv $CR_AIK/image-new.img $CR_OUT/$CR_IMAGE_NAME.img
	du -k "$CR_OUT/$CR_IMAGE_NAME.img" | cut -f1 >sizkT
	sizkT=$(head -n 1 sizkT)
	rm -rf sizkT
	echo " "
	$CR_AIK/cleanup.sh
	# Respect CLEAN build rules
	BUILD_CLEAN
}

# Single Target Build Function
BUILD()
{
  case "$CR_TARGET" in
    1) echo " Galaxy S9 INTL"; CR_CONFIG_SPLIT=$CR_CONFIG_G960; CR_CONFIG_REGION=$CR_CONFIG_INTL; CR_VARIANT=$CR_VARIANT_G960F; export CONFIG_MACH_EXYNOS9810_STARLTE_EUR_OPEN=y ;;
    2) echo " Galaxy S9+ INTL"; CR_CONFIG_SPLIT=$CR_CONFIG_G965; CR_CONFIG_REGION=$CR_CONFIG_INTL; CR_VARIANT=$CR_VARIANT_G965F; export CONFIG_MACH_EXYNOS9810_STAR2LTE_EUR_OPEN=y ;;
    3) echo " Galaxy Note9 INTL"; CR_CONFIG_SPLIT=$CR_CONFIG_N960; CR_CONFIG_REGION=$CR_CONFIG_INTL; CR_VARIANT=$CR_VARIANT_N960F; export CONFIG_MACH_EXYNOS9810_CROWNLTE_EUR_OPEN=y ;;
    *) echo "Invalid international target: $CR_TARGET"; exit 1 ;;
  esac
  CR_CONFIG=$CR_CONFIG_9810
  BUILD_COMPILER || exit 1
  BUILD_IMAGE_NAME
  BUILD_GENERATE_CONFIG
  BUILD_OPTIONS
  BUILD_ZIMAGE
  BUILD_DTB
  if [ "$CR_MKZIP" = "y" ]; then PACK_KERNEL_ZIP; else PACK_BOOT_IMG; BUILD_OUT; fi
}

# Multi-Target Build Function
BUILD_ALL(){
  echo "Compiling all three international devices; flashable ZIP is mandatory."
  CR_MKZIP=y
  mkdir -p "$CR_PRODUCT"
  rm -f "$CR_PRODUCT"/*.zip
  CR_TARGET=1; BUILD
  export -n CONFIG_MACH_EXYNOS9810_STARLTE_EUR_OPEN
  CR_TARGET=2; BUILD
  export -n CONFIG_MACH_EXYNOS9810_STAR2LTE_EUR_OPEN
  CR_TARGET=3; BUILD
  export -n CONFIG_MACH_EXYNOS9810_CROWNLTE_EUR_OPEN
  [ -s "$CR_PRODUCT/$zver.zip" ] || { echo "All-device flashable ZIP was not created."; exit 1; }
  unzip -tq "$CR_PRODUCT/$zver.zip" || exit 1
}

# Preconfigured Debug build
BUILD_DEBUG(){
echo "----------------------------------------------"
echo " DEBUG : Debug build initiated "
CR_TARGET=5
CR_COMPILER=4
CR_SELINUX=0
CR_KSU="y"
CR_CLEAN="n"
echo " DEBUG : Set Build options "
echo " DEBUG : Variant  : $CR_VARIANT_N960F"
echo " DEBUG : Compiler : Clang 20"
echo " DEBUG : Selinux  : $CR_SELINUX (Debug)"
echo " DEBUG : Clean    : $CR_CLEAN"
echo "----------------------------------------------"
BUILD
echo "----------------------------------------------"
echo " DEBUG : build completed "
echo "----------------------------------------------"
exit 0;
}

# Automated GitHub Release Function
BUILD_GITHUB_RELEASE(){
echo "----------------------------------------------"
echo " Initiating Automated GitHub Release Build "
echo " This will compile 4 ZIPs (Enforcing/Permissive + KSU/No-KSU)"
echo " Note: Performing 1 initial clean, then using dirty builds to save time."
echo "----------------------------------------------"

CR_MKZIP="y"
CR_CLEAN="n"

echo "=== [0/4] Initial Workspace Cleanup ==="
rm -r -f $CR_DTB
rm -r -f $CR_KERNEL
rm -rf $CR_DTS/.*.tmp
rm -rf $CR_DTS/.*.cmd
rm -rf $CR_DTS/*.dtb
rm -rf $CR_DIR/.config
rm -rf $CR_DIR/.version
rm -rf out/
rm -rf $CR_OUTZIP
echo " Cleanup done. Starting fast incremental builds..."
echo "----------------------------------------------"

# 1. Enforcing, No KSU
echo "=== [1/4] Building Enforcing - No KSU ==="
CR_SELINUX=2
CR_KSU="n"
BUILD_ALL

# 2. Enforcing, KSU
echo "=== [2/4] Building Enforcing - KernelSU ==="
CR_SELINUX=2
CR_KSU="y"
BUILD_ALL

# 3. Permissive, No KSU
echo "=== [3/4] Building Permissive - No KSU ==="
CR_SELINUX=1
CR_KSU="n"
BUILD_ALL

# 4. Permissive, KSU
echo "=== [4/4] Building Permissive - KernelSU ==="
CR_SELINUX=1
CR_KSU="y"
BUILD_ALL

echo "----------------------------------------------"
echo " GitHub Release Builds Completed Successfully! "
echo " Check $CR_PRODUCT directory for your 4 new ZIP files."
echo "----------------------------------------------"
exit 0;
}

# Pack All Images into ZIP

INJECT_ZIP_METADATA() {
  local ub="$CR_OUTZIP/META-INF/com/google/android/update-binary"
  [ -f "$ub" ] || { echo "Installer update-binary missing."; return 1; }
  local k_ver r_ver ksu_ver susfs_ver selinux_stat
    k_ver=$(awk -F'= *' '/^VERSION =/{v=$2} /^PATCHLEVEL =/{p=$2} /^SUBLEVEL =/{s=$2} END{print v"."p"."s}' Makefile)
  r_ver="\${CR_VERSION:-unknown}"
  if [[ "$CR_KSU" =~ ^[yY]$ ]]; then
    ksu_ver="v3.4.2 (33355)"
  else
    ksu_ver="disabled"
  fi
  susfs_ver=$(grep -oE 'SUSFS_VERSION[[:space:]]+"[^"]+"' include/linux/susfs.h 2>/dev/null | head -n1 | sed -E 's/.*"(.*)"/\1/')
  [ -z "$susfs_ver" ] && susfs_ver="unknown"
  if [ "\$CR_SELINUX" = "1" ]; then
    selinux_stat="Permissive"
  else
    selinux_stat="Enforcing"
  fi
  sed -i \
    -e "s|__KERNEL_VER__|\${k_ver}|g" \
    -e "s|__RELEASE_VER__|\${r_ver}|g" \
    -e "s|__KSU_VER__|\${ksu_ver}|g" \
    -e "s|__SUSFS_VER__|\${susfs_ver}|g" \
    -e "s|__SELINUX_STAT__|\${selinux_stat}|g" \
    "$ub"
}

PACK_KERNEL_ZIP() {
echo "----------------------------------------------"
echo " Packing ZIP "

# Variables
CR_BASE_KERNEL=$CR_OUTZIP/floyd/G960F-kernel
CR_BASE_DTB=$CR_OUTZIP/floyd/G960F-dtb

# Check packages
if ! dpkg-query -W -f='${Status}' bsdiff  | grep "ok installed"; then 
	echo "bsdiff is missing and is required for ZIP Packaging."
	if [ -n "${GITHUB_ACTIONS:-}" ]; then INSTALL_BSDIFF="y"; else read -p "Do you want to install bsdiff? This requires sudo privileges. (y/n) > " INSTALL_BSDIFF; fi
	if [ "$INSTALL_BSDIFF" = "y" ]; then
		echo "installing bsdiff."
		sudo apt update
		sudo apt install -y bsdiff
		if ! dpkg-query -W -f='${Status}' bsdiff | grep "ok installed"; then
			echo "Failed to install bsdiff. Please try installing it manually."
			exit 0;
		fi
	else
		echo "Please install bsdiff with sudo apt install bsdiff and try again."
		exit 0;
	fi
fi

# Initalize with base image (Starlte)
if [ "$CR_TARGET" = "1" ]; then # Always must run ONCE during BUILD_ALL otherwise fail. Setup directories
	echo " "
	echo " Kernel Zip Packager "
	echo " Base Target "
	echo " Clean Out directory "
	echo " "
	rm -rf $CR_OUTZIP
	cp -r $CR_ZIP $CR_OUTZIP
	echo " "
	echo " Copying $CR_BASE_KERNEL "
	echo " Copying $CR_BASE_DTB "
	echo " "
	if [ ! -e $CR_KERNEL ] || [ ! -e $CR_DTB ]; then
        echo " Kernel not found!"
        exit 1;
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
		bsdiff $CR_BASE_KERNEL $CR_KERNEL $CR_OUTZIP/floyd/$CR_VARIANT-kernel
		if [ ! -e $CR_OUTZIP/floyd/$CR_VARIANT-kernel ]; then
			echo "ERROR: bsdiff $CR_BASE_KERNEL $CR_KERNEL $CR_OUTZIP/floyd/$CR_VARIANT-kernel Failed!"
			exit 0;
		fi
		bsdiff $CR_BASE_DTB $CR_DTB $CR_OUTZIP/floyd/$CR_VARIANT-dtb
		if [ ! -e $CR_OUTZIP/floyd/$CR_VARIANT-kernel ]; then
			echo "ERROR: bsdiff $CR_BASE_KERNEL $CR_DTB $CR_OUTZIP/floyd/$CR_VARIANT-dtb Failed!"
			exit 0;
		fi
	fi
fi
if [ "$CR_TARGET" = "3" ]; then # Final kernel build (N960F)
	echo " Generating ZIP Package for $CR_NAME-$CR_VERSION-$CR_DATE"
	sed -i "s/fkv/$zver/g" $CR_OUTZIP/META-INF/com/google/android/update-binary
          INJECT_ZIP_METADATA
	cd "$CR_OUTZIP" && zip -qr "$CR_PRODUCT/$zver.zip" . && cd "$CR_DIR" || exit 1
          [ -s "$CR_PRODUCT/$zver.zip" ] || exit 1
          unzip -tq "$CR_PRODUCT/$zver.zip" || exit 1
	du -k "$CR_PRODUCT/$zver.zip" | cut -f1 >sizdz
	sizdz=$(head -n 1 sizdz)
	rm -rf sizdz
	echo " "
	echo "----------------------------------------------"
	echo "$CR_NAME kernel build finished."
	echo "Compiled Package Size = $sizdz Kb"
	echo "$zver.zip Ready"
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
echo "1) starlte"
echo "2) star2lte"
echo "3) crownlte"
echo "4) starltekor"
echo "5) star2ltekor"
echo "6) crownltekor"
echo  ""
echo "7) Build ZIP for all devices"
echo ""
echo "8) Build GitHub Release ZIPs (4 ZIPs)"
echo ""
echo "9) Abort"
echo "----------------------------------------------"
if [ "${CI_NON_INTERACTIVE:-0}" = "1" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then CR_TARGET="${CR_TARGET:-2}"; else read -p "Please select your build target (1-4) > " CR_TARGET; fi
echo "----------------------------------------------"

if [ "$CR_TARGET" = "9" ]; then
echo "Build Aborted"
exit
fi

# If GitHub Release is selected, bypass the manual inputs and jump straight to compiler selection
if [ "$CR_TARGET" = "8" ]; then
echo " "
echo "1) Google Clang 12 (LLVM +LTO)"
echo "2) Google Clang 14 (LLVM +LTO)"
echo "3) Google Clang 18 (LLVM +LTO PGO Bolt MLGO Polly)"
echo "4) Google Clang 20 (LLVM +LTO PGO Bolt MLGO Polly)"
echo "5) Neutron Clang 18 (^)"
echo "6) Neutron Clang 19 (^)"
echo "7) Neutron Clang 20 (BETA)"
echo "8) Other (Apollo/toolchain/clang-custom)"
echo " "
if [ "${CI_NON_INTERACTIVE:-0}" = "1" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then CR_COMPILER="${CR_COMPILER:-4}"; else read -p "Please select your compiler (1-8) > " CR_COMPILER; fi
echo " "
BUILD_GITHUB_RELEASE
exit
fi

echo " "
echo "1) Google Clang 12 (LLVM +LTO)"
echo "2) Google Clang 14 (LLVM +LTO)"
echo "3) Google Clang 18 (LLVM +LTO PGO Bolt MLGO Polly)"
echo "4) Google Clang 20 (LLVM +LTO PGO Bolt MLGO Polly)"
echo "5) Neutron Clang 18 (^)"
echo "6) Neutron Clang 19 (^)"
echo "7) Neutron Clang 20 (BETA)"
echo "8) Other (Apollo/toolchain/clang-custom)"
echo " "
if [ "${CI_NON_INTERACTIVE:-0}" = "1" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then CR_COMPILER="${CR_COMPILER:-4}"; else read -p "Please select your compiler (1-8) > " CR_COMPILER; fi
echo " "
echo "1) SELinux Permissive "  "2) SELinux Enforcing"
echo " "
if [ "${CI_NON_INTERACTIVE:-0}" = "1" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then CR_SELINUX="${CR_SELINUX:-2}"; else read -p "Please select your SElinux mode (1-2) > " CR_SELINUX; fi
echo " "
if [ "${CI_NON_INTERACTIVE:-0}" = "1" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then CR_KSU="${CR_KSU:-y}"; else read -p "Enable KernelSU? (y/n) > " CR_KSU; fi
echo " "
if [ "${CI_NON_INTERACTIVE:-0}" = "1" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then CR_CLEAN="${CR_CLEAN:-n}"; else read -p "Clean Builds? (y/n) > " CR_CLEAN; fi
echo " "

# Validate options
if ! [[ "$CR_TARGET" =~ ^[1-9]$ ]]; then
    CR_TARGET=$DEFAULT_TARGET
    echo " No target selected, defaulting to star2ltekor"
fi

if ! [[ "$CR_COMPILER" =~ ^[1-8]$ ]]; then
    CR_COMPILER=$DEFAULT_COMPILER
fi

if ! [[ "$CR_SELINUX" =~ ^[1-2]$ ]]; then
    CR_SELINUX=$DEFAULT_SELINUX
fi

if ! [[ "$CR_KSU" =~ ^[yYnN]$ ]]; then
    CR_KSU=$DEFAULT_KSU
fi
if ! [[ "$CR_CLEAN" =~ ^[yYnN]$ ]]; then
    CR_CLEAN=$DEFAULT_CLEAN
fi

# Call functions
if [ "$CR_TARGET" = "4" ]; then
  CR_MKZIP=y
  BUILD_ALL
else
  CR_MKZIP=n
  BUILD
fi
