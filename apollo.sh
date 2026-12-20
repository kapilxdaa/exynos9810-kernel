#!/bin/bash
set -e
#
# Apollo Build Script V3.5
# For Exynos9810 (International Only - Enforcing + KazeSU + Auto-detected SUSFS)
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
CR_TC=${CR_TC:-../compiler}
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
CR_VERSION=V1.16
CR_NAME=DS-ACK
# Thread count
CR_JOBS=$(nproc --all)
# Target Android version
CR_ANDROID=q
CR_PLATFORM=13.0.0
# Current Date
CR_DATE=${CR_BUILD_DATE:-$(date +%d.%m.%Y)}
CR_BUILD_RUN_NUMBER=${CR_BUILD_RUN_NUMBER:-0}
if ! [[ "$CR_BUILD_RUN_NUMBER" =~ ^[0-9]+$ ]]; then
	echo "ERROR: CR_BUILD_RUN_NUMBER must be numeric."
	exit 1
fi

# General init
# This branch uses the pinned KazeSU backend with optional source-detected SUSFS.
# The KazeSU revision is pinned by the KernelSU git submodule entry.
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

# SELinux mode is selected by workflow; default to Enforcing.
CR_SELINUX_MODE=${CR_SELINUX_MODE:-enforcing}
case "$CR_SELINUX_MODE" in
	enforcing|permissive) ;;
	*) echo "ERROR: CR_SELINUX_MODE must be enforcing or permissive."; exit 1 ;;
esac
CR_SELINUX="2"
CR_KSU="y"
CR_MKZIP="n"
SUSFS_DETECTED="n"
SUSFS_VERSION=""
SUSFS_EXPECTED_VERSION="v2.3.0"
# KazeSU source pin (fixed commit; do not follow the legacy branch tip).
CR_KSU_PIN="62ec6a9dec4876ac99d7c482dd86a6d9fb95c50f"
CR_KSU_SOURCE_MODE=${CR_KSU_SOURCE_MODE:-fixed}
CR_KSU_COMMIT=${CR_KSU_COMMIT:-$CR_KSU_PIN}
CR_KSU_TAG=${CR_KSU_TAG:-v4.3.0}
case "$CR_KSU_SOURCE_MODE" in
	fixed|latest) ;;
	*) echo "ERROR: CR_KSU_SOURCE_MODE must be fixed or latest."; exit 1 ;;
esac

# Default Compilation
DEFAULT_TARGET=2   # star2lte (Galaxy S9+)
DEFAULT_CLEAN=n    # dirty
#####################################################

VERIFY_KAZESU_SOURCE()
{
	local source_lock="$CR_DIR/KernelSU/KAZESU_SOURCE.lock"
	local locked_commit
	if [ ! -s "$CR_DIR/KernelSU/kernel/Kbuild" ] || [ ! -s "$source_lock" ]; then
		echo "ERROR: KazeSU source snapshot is missing or incomplete."
		exit 1
	fi
	locked_commit=$(awk -F= '$1=="COMMIT" {print $2}' "$source_lock")
	if ! [[ "$CR_KSU_COMMIT" =~ ^[0-9a-f]{40}$ ]] || [ "$locked_commit" != "$CR_KSU_COMMIT" ]; then
		echo "ERROR: KazeSU source lock mismatch. Expected $CR_KSU_COMMIT, found ${locked_commit:-missing}."
		exit 1
	fi
	if [ "$CR_KSU_SOURCE_MODE" = "fixed" ] && [ "$CR_KSU_COMMIT" != "$CR_KSU_PIN" ]; then
		echo "ERROR: Fixed KazeSU source must use pinned commit $CR_KSU_PIN."
		exit 1
	fi
	echo "Verified KazeSU source: $CR_KSU_SOURCE_MODE | $CR_KSU_COMMIT | $CR_KSU_TAG"
}

# Require and validate the checked-in SUSFS source and KazeSU backend.
DETECT_SUSFS()
{
	local version_file="$CR_DIR/include/linux/susfs.h"
	local susfs_impl="$CR_DIR/fs/susfs.c"
	local has_header="n"
	local has_impl="n"

	SUSFS_DETECTED="n"
	SUSFS_VERSION=""

	[ -s "$version_file" ] && has_header="y"
	[ -s "$susfs_impl" ] && has_impl="y"

	if [ "$has_header" != "y" ] || [ "$has_impl" != "y" ]; then
		echo "ERROR: SUSFS v2.3.0 is mandatory, but include/linux/susfs.h or fs/susfs.c is missing."
		exit 1
	fi


	# Accept normal spacing or tabs in the SUSFS version define.
	SUSFS_VERSION=$(awk '
		/^[[:space:]]*#define[[:space:]]+SUSFS_VERSION[[:space:]]+"/ {
			line=$0
			sub(/^[^"]*"/, "", line)
			sub(/".*$/, "", line)
			print line
			exit
		}
	' "$version_file")
	if [ -z "$SUSFS_VERSION" ]; then
		echo "ERROR: SUSFS source exists but SUSFS_VERSION is missing."
		exit 1
	fi
	if [ "$SUSFS_VERSION" != "$SUSFS_EXPECTED_VERSION" ]; then
		echo "ERROR: SUSFS version mismatch. Expected $SUSFS_EXPECTED_VERSION, found $SUSFS_VERSION."
		exit 1
	fi
 	VERIFY_KAZESU_SOURCE
	echo "Verified local SUSFS source: $SUSFS_VERSION"
	# Verify the exact checked-in SUSFS implementation against SUSFS.lock.
	local lock_file="$CR_DIR/SUSFS.lock"
	if [ ! -s "$lock_file" ]; then
		echo "ERROR: SUSFS.lock is missing; refusing an unlocked SUSFS build."
		exit 1
	fi
	local lock_version
	lock_version=$(awk -F= '$1=="SUSFS_VERSION" {print $2}' "$lock_file")
	if [ "$lock_version" != "$SUSFS_EXPECTED_VERSION" ]; then
		echo "ERROR: SUSFS.lock version mismatch. Expected $SUSFS_EXPECTED_VERSION, found ${lock_version:-missing}."
		exit 1
	fi
	while IFS='=' read -r locked_path locked_blob; do
		case "$locked_path" in
			""|\#*|SUSFS_VERSION|UPSTREAM_REPO|UPSTREAM_BRANCH|UPSTREAM_COMMIT|LOCAL_INTEGRATION_BASE|LOCAL_INTEGRATION_HEAD) continue ;;
		esac
		if [ -z "$locked_blob" ] || [ ! -s "$CR_DIR/$locked_path" ]; then
			echo "ERROR: SUSFS.lock entry is missing or empty: $locked_path"
			exit 1
		fi
		local actual_blob
		actual_blob=$(git -C "$CR_DIR" hash-object "$CR_DIR/$locked_path")
		if [ "$actual_blob" != "$locked_blob" ]; then
			echo "ERROR: Locked SUSFS integration file changed: $locked_path (expected $locked_blob, found $actual_blob)."
			exit 1
		fi
	done < "$lock_file"
	echo "Verified SUSFS lock: $SUSFS_VERSION | checked-in integration files match SUSFS.lock."


	local required_files=(
		"$CR_DIR/KernelSU/kernel/Kconfig"
		"$CR_DIR/KernelSU/kernel/core/init.c"
		"$CR_DIR/KernelSU/kernel/selinux/selinux.c"
		"$CR_DIR/KernelSU/kernel/supercall/supercall.c"
		"$CR_DIR/KernelSU/kernel/supercall/dispatch.c"
		"$CR_DIR/include/linux/susfs_def.h"
		"$CR_DIR/fs/stat.c"
		"$CR_DIR/fs/statfs.c"
		"$CR_DIR/fs/compat.c"
		"$CR_DIR/fs/readdir.c"
		"$CR_DIR/fs/notify/fdinfo.c"
		"$CR_DIR/fs/proc/fd.c"
		"$CR_DIR/fs/proc/base.c"
		"$CR_DIR/fs/proc/cmdline.c"
		"$CR_DIR/fs/proc/task_mmu.c"
		"$CR_DIR/fs/namei.c"
		"$CR_DIR/fs/exec.c"
		"$CR_DIR/fs/open.c"
		"$CR_DIR/kernel/sys.c"
		"$CR_DIR/kernel/reboot.c"
		"$CR_DIR/kernel/kallsyms.c"
		"$CR_DIR/mm/memory.c"
		"$CR_DIR/security/selinux/avc.c"
	)
	for source_file in "${required_files[@]}"; do
		if [ ! -s "$source_file" ]; then
			echo "ERROR: SUSFS $SUSFS_VERSION source is incomplete: $source_file is missing."
			exit 1
		fi
	done

	local checks=(
		"KernelSU/kernel/Kconfig:config KSU_SUSFS"
		"KernelSU/kernel/core/init.c:susfs_init();"
		"KernelSU/kernel/selinux/selinux.c:susfs_is_current_ksu_domain"
		"KernelSU/kernel/supercall/supercall.c:SUSFS_MAGIC"
		"KernelSU/kernel/supercall/dispatch.c:ksu_handle_susfs_cmd"
		"fs/readdir.c:susfs_is_inode_sus_path"
		"fs/compat.c:susfs_is_inode_sus_path"
		"fs/stat.c:susfs_sus_kstat_spoof_generic_fillattr"
		"fs/statfs.c:susfs_sus_kstat_spoof_vfs_statfs"
		"fs/proc/fd.c:susfs_sus_kstat_spoof_proc_fd_seq_show"
		"fs/notify/fdinfo.c:susfs_sus_kstat_spoof_inotify_fdinfo"
		"fs/proc/task_mmu.c:SUSFS_IS_INODE_SUS_MAP"
		"fs/namei.c:SUSFS_IS_INODE_OPEN_REDIRECT"
		"fs/proc/cmdline.c:susfs_spoof_cmdline_or_bootconfig"
		"fs/namespace.c:susfs_get_non_sus_mnt_id_from_mnt"
		"fs/exec.c:ksu_handle_execveat"
		"fs/open.c:ksu_handle_faccessat"
		"fs/read_write.c:ksu_is_init_rc_hook_enabled"
		"drivers/input/input.c:ksu_is_input_hook_enabled"
		"kernel/sys.c:ksu_handle_setresuid"
		"kernel/reboot.c:ksu_handle_sys_reboot"
	)
	for check in "${checks[@]}"; do
		local source_file="${check%%:*}"
		local marker="${check#*:}"
		if ! grep -Fq "$marker" "$CR_DIR/$source_file"; then
			echo "ERROR: SUSFS $SUSFS_VERSION integration marker '$marker' is missing in $source_file."
			exit 1
		fi
	done

	SUSFS_DETECTED="y"
	echo "SUSFS Detection: ENABLED ($SUSFS_VERSION) - source, integration markers, and lock verified."
}

# Compiler Setup (Google Clang 20.0.0-r547379)
BUILD_COMPILER()
{
	CR_CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/73e0cbdc73d200e2bd0ccb3cab71ba6db7675a91/clang-r547379.tar.gz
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
	if [ "$CR_ALL_DEVICES" = "y" ]; then
		zver=$CR_NAME-$CR_VERSION-Exynos9810-$CR_DATE
	else
		zver=$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_DATE
	fi
}

# Build options
BUILD_OPTIONS()
{
	# Display the selected mode; BUILD_ZIMAGE validates it against the final .config.
	case "$CR_SELINUX_MODE" in
		enforcing) SELINUX_DISPLAY="Enforcing" ;;
		permissive) SELINUX_DISPLAY="Permissive" ;;
		*) echo "ERROR: Invalid SELinux mode: $CR_SELINUX_MODE"; exit 1 ;;
	esac

	# Match KernelSU/kernel/Kbuild: use the checked-out Git revision when
	# KazeSU metadata exists, otherwise use the immutable vendored source lock.
	local KSU_LOCAL_VERSION=""
	local KSU_LOCK="$CR_DIR/KernelSU/KAZESU_SOURCE.lock"
	if [ -e "$CR_DIR/KernelSU/.git" ]; then
		KSU_LOCAL_VERSION=$(git -C "$CR_DIR/KernelSU/kernel" rev-list --count HEAD)
		KSU_GIT_TAG=$(git -C "$CR_DIR/KernelSU/kernel" describe --abbrev=0 --tags 2>/dev/null || echo "v4.1.0")
	else
		if [ ! -s "$KSU_LOCK" ]; then
			echo "ERROR: KazeSU source lock is missing; cannot calculate version code."
			exit 1
		fi
		KSU_LOCAL_VERSION=$(awk -F= '$1=="LOCAL_VERSION" {print $2}' "$KSU_LOCK")
		KSU_GIT_TAG=$(awk -F= '$1=="TAG" {print $2}' "$KSU_LOCK")
	fi
	if ! [[ "$KSU_LOCAL_VERSION" =~ ^[0-9]+$ ]]; then
		echo "ERROR: Invalid KazeSU LOCAL_VERSION: ${KSU_LOCAL_VERSION:-missing}"
		exit 1
	fi
	KSU_VERSION=$((30000 + KSU_LOCAL_VERSION + 700))

	local ENV_TYPE="Dirty Build"
	[[ "$CR_CLEAN" =~ ^[yY]$ ]] && ENV_TYPE="Clean Build"

	echo "----------------------------------------------"
	echo " Apollo Kernel Build Options"
	echo "----------------------------------------------"
	printf " %-16s - %s\n" "Kernel Name" "$CR_IMAGE_NAME"
	printf " %-16s - %s\n" "Device" "$CR_VARIANT"
	printf " %-16s - %s\n" "Compiler" "Google Clang 20.0.0-r547379"
	printf " %-16s - %s\n" "Env" "$ENV_TYPE"
	printf " %-16s - %s\n" "SELinux" "$SELINUX_DISPLAY"
	printf " %-16s - %s\n" "KazeSU Source" "${CR_KSU_SOURCE_MODE} (${CR_KSU_COMMIT:0:8})"
	printf " %-16s - %s\n" "KazeSU Version" "${CR_KSU_TAG:-unknown}"
	printf " %-16s - %s\n" "KazeSU Code" "$KSU_VERSION"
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

	echo " Building SELinux $CR_SELINUX_MODE Kernel"

	echo " Verifying KazeSU integration"
	VERIFY_KAZESU_SOURCE
	if [ ! -f "$CR_DIR/KernelSU/kernel/Kconfig" ]; then
		echo " ERROR: KazeSU kernel Kconfig is missing."
		exit 1
	fi
	if ! grep -Fq 'config KSU_SUSFS' "$CR_DIR/KernelSU/kernel/Kconfig"; then
		echo " ERROR: Pinned KazeSU source does not provide the KSU_SUSFS backend."
		exit 1
	fi
	for feature in SUS_PATH SUS_MOUNT SUS_KSTAT SPOOF_UNAME ENABLE_LOG HIDE_KSU_SUSFS_SYMBOLS SPOOF_CMDLINE_OR_BOOTCONFIG OPEN_REDIRECT SUS_MAP; do
		if ! grep -Fq "config KSU_SUSFS_$feature" "$CR_DIR/KernelSU/kernel/Kconfig"; then
			echo " ERROR: KazeSU Kconfig is missing SUSFS feature $feature."
			exit 1
		fi
	done
	if [ ! -L "$CR_DIR/drivers/kernelsu" ] || [ "$(readlink "$CR_DIR/drivers/kernelsu")" != "../KernelSU/kernel" ]; then
		echo " drivers/kernelsu must link to ../KernelSU/kernel"
		exit 1
	fi
	if ! grep -q 'obj-$(CONFIG_KSU) += kernelsu/' "$CR_DIR/drivers/Makefile" ||
	   ! grep -q 'source "drivers/kernelsu/Kconfig"' "$CR_DIR/drivers/Kconfig"; then
		echo " KazeSU driver Makefile/Kconfig integration is incomplete"
		exit 1
	fi

	# Backport Linux 4.9 compatibility for KazeSU allocation helpers.
	python3 - "$CR_DIR/KernelSU/kernel/compat/kernel_compat.h" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
source = path.read_text()
anchor = '#include <linux/version.h>\n'
compat = """#if LINUX_VERSION_CODE < KERNEL_VERSION(4, 12, 0)
#ifndef kvcalloc
#define kvcalloc(n, size, flags) kcalloc((n), (size), (flags))
#endif
#endif
"""
if 'define kvcalloc(' not in source:
    if source.count(anchor) != 1:
        raise SystemExit("KazeSU compatibility patch: kernel_compat.h version include anchor not unique")
    source = source.replace(anchor, anchor + compat, 1)
    path.write_text(source)
    print("Applied Linux 4.9 kvcalloc compatibility")
else:
    print("Linux 4.9 kvcalloc compatibility already present")
PY

	# Backport ratelimit state to file scope for Linux 4.9 compatibility.
	python3 - "$CR_DIR/KernelSU/kernel/policy/su_request.c" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
source = path.read_text()
old_call = '        pr_warn_ratelimited("su_request: queue full, deny uid=%u\\n", uid);'
new_call = '        if (__ratelimit(&su_req_ratelimit))\n            pr_warn("su_request: queue full, deny uid=%u\\n", uid);'

if old_call in source:
    include = '#include <linux/pid.h>\n'
    if source.count(include) != 1:
        raise SystemExit("KazeSU compatibility patch: expected pid.h include exactly once")
    source = source.replace(include, include + '#include <linux/ratelimit.h>\n', 1)
    anchor = '#define SU_REQUEST_TIMEOUT_MAX_SECS 120ULL\n'
    if source.count(anchor) != 1:
        raise SystemExit("KazeSU compatibility patch: timeout define anchor not found uniquely")
    source = source.replace(anchor, anchor + '\nstatic DEFINE_RATELIMIT_STATE(su_req_ratelimit,\n                              DEFAULT_RATELIMIT_INTERVAL,\n                              DEFAULT_RATELIMIT_BURST);\n', 1)
    source = source.replace(old_call, new_call, 1)
    path.write_text(source)
    print("Applied Linux 4.9 ratelimit compatibility fix to KazeSU su_request.c")
elif 'su_req_ratelimit' in source and 'pr_warn_ratelimited(' not in source:
    print("Linux 4.9 ratelimit compatibility fix already present")
else:
    raise SystemExit("KazeSU compatibility patch: source did not match expected upstream layout")
PY
	# Backport Linux 4.9 boottime and vmalloc-capable kvcalloc compatibility.
	python3 - "$CR_DIR/KernelSU/kernel" <<'PY'
import pathlib
import sys

root = pathlib.Path(sys.argv[1])

for rel in ("policy/su_request.c", "feature/veil.c"):
    path = root / rel
    source = path.read_text()
    source = source.replace("ktime_get_boottime_ns()", "ktime_to_ns(ktime_get_boottime())")
    if "ktime_to_ns(ktime_get_boottime())" not in source:
        raise SystemExit(f"KazeSU compatibility patch: boottime call not found in {rel}")
    if "#include <linux/timekeeping.h>" not in source:
        if "#include <linux/ktime.h>\n" in source:
            anchor = "#include <linux/ktime.h>\n"
        else:
            anchor = "#include <linux/string.h>\n"
        if source.count(anchor) != 1:
            raise SystemExit(f"KazeSU compatibility patch: include anchor not unique in {rel}")
        source = source.replace(anchor, anchor + "#include <linux/timekeeping.h>\n", 1)
    path.write_text(source)

header = root / "compat/kernel_compat.h"
source = header.read_text()
decl = "void *ksu_compat_kvcalloc(size_t n, size_t size, gfp_t flags);"
if decl not in source:
    anchor = "#include <linux/version.h>\n"
    if source.count(anchor) != 1:
        raise SystemExit("KazeSU compatibility patch: kernel_compat.h include anchor not unique")
    source = source.replace(anchor, anchor + "#include <linux/slab.h>\n" + decl + "\n", 1)
    header.write_text(source)

compat = root / "compat/kernel_compat.c"
source = compat.read_text()
func = """void *ksu_compat_kvcalloc(size_t n, size_t size, gfp_t flags)
{
    if (size && n > (size_t)-1 / size)
        return NULL;
    return __kvmalloc(n * size, flags | __GFP_ZERO);
}

"""
if "void *ksu_compat_kvcalloc(" not in source:
    anchor = "#if LINUX_VERSION_CODE < KERNEL_VERSION(6, 12, 0)\n"
    if source.count(anchor) != 1:
        raise SystemExit("KazeSU compatibility patch: __kvmalloc insertion anchor not unique")
    source = source.replace(anchor, func + anchor, 1)
    compat.write_text(source)

dispatch = root / "supercall/dispatch.c"
source = dispatch.read_text()
import re
patched, replacements = re.subn(r'(?<![A-Za-z0-9_])kvcalloc\(', 'ksu_compat_kvcalloc(', source)
if replacements:
    source = patched
    dispatch.write_text(source)
    print(f"Applied Linux 4.9 kvcalloc compatibility to {replacements} call(s)")
elif "ksu_compat_kvcalloc(" in source:
    print("Linux 4.9 kvcalloc compatibility already applied; leaving dispatch.c unchanged")
else:
    raise SystemExit("KazeSU compatibility patch: dispatch allocation calls not found")

print("Applied Linux 4.9 boottime and kvcalloc compatibility")
PY
	echo "CONFIG_KSU=y" >> "$CR_DEFCONFIG/tmp_defconfig"
	if [ "$SUSFS_DETECTED" = "y" ]; then
		cat >> "$CR_DEFCONFIG/tmp_defconfig" <<'EOF'
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_SUS_PATH=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
CONFIG_KSU_SUSFS_ENABLE_LOG=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
CONFIG_KSU_SUSFS_SUS_MAP=y
# CONFIG_KSU_MANUAL_HOOK is not set
EOF
		echo " Enabling KazeSU SUSFS backend ($SUSFS_VERSION)"
	else
		cat >> "$CR_DEFCONFIG/tmp_defconfig" <<'EOF'
CONFIG_KSU_MANUAL_HOOK=y
CONFIG_KSU_MANUAL_HOOK_AUTO_SETUID_HOOK=y
CONFIG_KSU_MANUAL_HOOK_AUTO_INITRC_HOOK=y
CONFIG_KSU_MANUAL_HOOK_AUTO_INPUT_HOOK=y
# CONFIG_KSU_SUSFS is not set
EOF
		echo " Enabling KazeSU manual hooks (SUSFS not present)"
	fi
	CR_IMAGE_NAME=$CR_IMAGE_NAME-KazeSU
	zver=$zver-KazeSU

	if [ "$SUSFS_DETECTED" = "y" ]; then
		CR_IMAGE_NAME=$CR_IMAGE_NAME-SUSFS
		zver=$zver-SUSFS
	fi
	CR_ARTIFACT_NAME=$CR_IMAGE_NAME-R$CR_BUILD_RUN_NUMBER
	CR_ZIP_NAME=$zver-R$CR_BUILD_RUN_NUMBER

	echo " $CR_VARIANT config generated "
	echo " "
	CR_CONFIG=tmp_defconfig
}

# Kernel information Function
BUILD_OUT()
{
	KSU_GIT_TAG=$CR_KSU_TAG
	if [ -e "$CR_DIR/KernelSU/.git" ]; then
		KSU_GIT_COUNT=$(git -C "$CR_DIR/KernelSU" rev-list --count HEAD)
	else
		KSU_GIT_COUNT=$(awk -F= '$1=="LOCAL_VERSION" {print $2}' "$CR_DIR/KernelSU/KAZESU_SOURCE.lock")
	fi
	if ! [[ "$KSU_GIT_COUNT" =~ ^[0-9]+$ ]]; then
		echo "ERROR: Invalid KazeSU LOCAL_VERSION in source metadata: ${KSU_GIT_COUNT:-missing}"
		exit 1
	fi
	KSU_VERSION=$((30000 + KSU_GIT_COUNT + 700))

	local ENV_TYPE="Dirty Build"
	[[ "$CR_CLEAN" =~ ^[yY]$ ]] && ENV_TYPE="Clean Build"

	echo "----------------------------------------------"
	echo " Apollo Kernel Build Summary"
	echo "----------------------------------------------"
	printf " %-16s - %s\n" "Kernel Name" "$CR_IMAGE_NAME"
	printf " %-16s - %s\n" "Device" "$CR_VARIANT"
	printf " %-16s - %s\n" "Compiler" "Google Clang 20.0.0-r547379"
	printf " %-16s - %s\n" "Env" "$ENV_TYPE"
	printf " %-16s - %s\n" "SELinux" "$SELINUX_DISPLAY"
	printf " %-16s - %s\n" "KazeSU Source" "${CR_KSU_SOURCE_MODE} (${CR_KSU_COMMIT:0:8})"
	printf " %-16s - %s\n" "KazeSU Version" "${CR_KSU_TAG:-unknown}"
	if [ "$SUSFS_DETECTED" = "y" ]; then
		printf " %-16s - %s\n" "SUSFS Version" "${SUSFS_VERSION:-Enabled}"
	fi
	echo "----------------------------------------------"
	echo " $CR_VARIANT kernel build finished."
	printf " %-16s - %s Kb\n" "Compiled DTB" "$sizdT"
	printf " %-16s - %s Kb\n" "Kernel Image" "$sizT"
	printf " %-16s - %s Kb\n" "Boot Image" "$sizkT"
	printf " %-16s - %s\n" "Output" "$CR_PRODUCT/$CR_ARTIFACT_NAME.img"
	echo "----------------------------------------------"
}

# Kernel Compile Function
BUILD_ZIMAGE()
{
	echo "----------------------------------------------"
	echo " "
	echo "Building zImage for $CR_VARIANT"
	CR_PHONE_VERSION_NAME=$CR_NAME-$CR_VERSION-$CR_VARIANT-$CR_DATE-KazeSU
	export LOCALVERSION=-$CR_PHONE_VERSION_NAME
	echo "Make $CR_CONFIG"
	$compile $CR_CONFIG
	# Apply the selected SELinux mode while retaining runtime setenforce support.
	scripts/config --file .config --enable SECURITY_SELINUX --enable SECURITY_SELINUX_DEVELOP --disable SECURITY_SELINUX_BOOTPARAM --disable SECURITY_SELINUX_DISABLE
	if [ "$CR_SELINUX_MODE" = "permissive" ]; then
		scripts/config --file .config --enable ALWAYS_PERMISSIVE
	else
		scripts/config --file .config --disable ALWAYS_PERMISSIVE
	fi
	scripts/config --file .config --enable KSU
	if [ "$SUSFS_DETECTED" = "y" ]; then
		scripts/config --file .config --enable KSU_SUSFS --disable KSU_MANUAL_HOOK
		for feature in SUS_PATH SUS_MOUNT SUS_KSTAT SPOOF_UNAME ENABLE_LOG HIDE_KSU_SUSFS_SYMBOLS SPOOF_CMDLINE_OR_BOOTCONFIG OPEN_REDIRECT SUS_MAP; do
			scripts/config --file .config --enable "KSU_SUSFS_$feature"
		done
	else
		scripts/config --file .config --disable KSU_SUSFS --enable KSU_MANUAL_HOOK
		for feature in AUTO_SETUID_HOOK AUTO_INITRC_HOOK AUTO_INPUT_HOOK; do
			scripts/config --file .config --enable "KSU_MANUAL_HOOK_$feature"
		done
	fi
	$compile olddefconfig
	grep -qx 'CONFIG_KSU=y' .config
	grep -qx 'CONFIG_SECURITY_SELINUX=y' .config
	grep -qx 'CONFIG_DEFAULT_SECURITY_SELINUX=y' .config
	grep -qx 'CONFIG_SECURITY_SELINUX_DEVELOP=y' .config
	if [ "$CR_SELINUX_MODE" = "permissive" ]; then
		grep -qx 'CONFIG_ALWAYS_PERMISSIVE=y' .config
		SELINUX_DISPLAY="Permissive"
	else
		! grep -qx 'CONFIG_ALWAYS_PERMISSIVE=y' .config
		SELINUX_DISPLAY="Enforcing"
	fi
	! grep -qx 'CONFIG_SECURITY_SELINUX_BOOTPARAM=y' .config
	! grep -qx 'CONFIG_SECURITY_SELINUX_DISABLE=y' .config
	if [ "$SUSFS_DETECTED" = "y" ]; then
		grep -qx 'CONFIG_KSU_SUSFS=y' .config
		! grep -qx 'CONFIG_KSU_MANUAL_HOOK=y' .config
		for feature in SUS_PATH SUS_MOUNT SUS_KSTAT SPOOF_UNAME ENABLE_LOG HIDE_KSU_SUSFS_SYMBOLS SPOOF_CMDLINE_OR_BOOTCONFIG OPEN_REDIRECT SUS_MAP; do
			grep -qx "CONFIG_KSU_SUSFS_$feature=y" .config
		done
		echo "Verified KazeSU SUSFS $SUSFS_VERSION backend and SELinux runtime toggle support."
	else
		grep -qx 'CONFIG_KSU_MANUAL_HOOK=y' .config
		! grep -qx 'CONFIG_KSU_SUSFS=y' .config
		for feature in AUTO_SETUID_HOOK AUTO_INITRC_HOOK AUTO_INPUT_HOOK; do
			grep -qx "CONFIG_KSU_MANUAL_HOOK_$feature=y" .config
		done
		echo "Verified KazeSU manual hooks (no SUSFS) and SELinux runtime toggle support."
	fi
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
	echo -n "SEANDROIDENFORCE" >> "$CR_AIK/image-new.img"
	mkdir -p "$CR_PRODUCT" "$CR_OUT"
	cp "$CR_AIK/image-new.img" "$CR_PRODUCT/$CR_ARTIFACT_NAME.img"
	mv "$CR_AIK/image-new.img" "$CR_OUT/$CR_ARTIFACT_NAME.img"
	sizkT=$(du -k "$CR_OUT/$CR_ARTIFACT_NAME.img" | cut -f1)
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
	echo " Compiling ALL International targets ($CR_SELINUX_MODE + KazeSU)"
	CR_MKZIP="y"
	CR_ALL_DEVICES="y"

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
	CR_VARIANT=$CR_VARIANT_G965F
	echo " DEBUG : Variant  : $CR_VARIANT"
	echo " DEBUG : Compiler : Google Clang 20.0.0-r547379"
	echo " DEBUG : SELinux  : $CR_SELINUX_MODE"
	echo " DEBUG : KazeSU  : Enabled"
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
		# Embed build metadata for the recovery installer; values come from this build.
		KSU_GIT_TAG=$CR_KSU_TAG
		LINUX_VERSION=$(make -s kernelversion 2>/dev/null || echo unknown)
		RELEASE_DISPLAY="${CR_NAME}-${CR_VERSION}"
		{
			printf 'LINUX_VERSION=%s\n' "$LINUX_VERSION"
			printf 'CR_NAME=%s\n' "$CR_NAME"
			printf 'CR_VERSION=%s\n' "$CR_VERSION"
			printf 'RELEASE_DISPLAY=%s\n' "$RELEASE_DISPLAY"
			printf 'BUILD_DATE=%s\n' "$CR_DATE"
			printf 'KSU_VERSION=%s\n' "$KSU_GIT_TAG"
			if [ "$SUSFS_DETECTED" = "y" ]; then
				printf 'SUSFS_VERSION=%s\n' "$SUSFS_VERSION"
			else
				printf 'SUSFS_VERSION=Disabled\n'
			fi
			printf 'SELINUX=%s\n' "$SELINUX_DISPLAY"
		} > "$CR_OUTZIP/floyd/installer-info"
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

	# Final kernel build (N960F / crownlte)
	if [ "$CR_TARGET" = "3" ]; then
		echo " Generating ZIP Package for $CR_ZIP_NAME"
		mkdir -p "$CR_PRODUCT"
		sed -i "s/fkv/$zver/g" "$CR_OUTZIP/META-INF/com/google/android/update-binary"
		(cd "$CR_OUTZIP" && zip -r "$CR_PRODUCT/$CR_ZIP_NAME.zip" *)
		sizdz=$(du -k "$CR_PRODUCT/$CR_ZIP_NAME.zip" | cut -f1)
		echo " "
		echo "----------------------------------------------"
		echo "$CR_NAME kernel build finished."
		echo "Compiled Package Size = $sizdz Kb"
		echo "$CR_PRODUCT/$CR_ZIP_NAME.zip Ready"
		echo "----------------------------------------------"
	fi
}

# Main Entry
[ -t 1 ] && clear
echo "----------------------------------------------"
echo "$CR_NAME $CR_VERSION Build Script by @kapilxda"
echo "Compiler: Google Clang 20.0.0-r547379 | SELinux: $CR_SELINUX_MODE | Root: KazeSU"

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
