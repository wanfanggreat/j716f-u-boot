#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0+
#
# Build U-Boot for the Lenovo Xiaoxin Pad Pro 2021 (TB-J716F).
#
# Usage:
#   CROSS_COMPILE=aarch64-linux-gnu- ./scripts/build-j716f.sh [output-dir]
#
# The output directory can also be set with O=<dir> or the first
# argument.  U-Boot requires ARCH=arm; CONFIG_ARM64=y selects the 64-bit
# build, while ARCH=arm64 only works for kconfig targets.
#
# The build is reproducible: SOURCE_DATE_EPOCH defaults to the HEAD
# commit date and TZ and LC_ALL are fixed.  A clean rebuild of the same
# commit produces identical u-boot-nodtb.bin and u-boot.dtb.

set -euo pipefail

srctree=$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUT=${O:-${1:-${srctree}/build-j716f}}
case $OUT in
/*) ;;
*) OUT=$PWD/$OUT ;;
esac
CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
JOBS=${JOBS:-$(nproc)}

export LC_ALL=C
export TZ=UTC
if [ -z "${SOURCE_DATE_EPOCH:-}" ]; then
	SOURCE_DATE_EPOCH=$(git -C "$srctree" show -s --format=%ct HEAD)
fi
export SOURCE_DATE_EPOCH

if [ -n "$(git -C "$srctree" status --porcelain)" ]; then
	echo "warning: $srctree is not clean; the U-Boot version" \
	     "string may carry a -dirty suffix" >&2
fi

make -C "$srctree" O="$OUT" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" j716f_defconfig
make -C "$srctree" O="$OUT" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" -j"$JOBS"

echo
echo "U-Boot for TB-J716F built:"
echo "  source commit:     $(git -C "$srctree" rev-parse HEAD)"
echo "  compiler:          $(${CROSS_COMPILE}gcc --version | head -1)"
echo "  SOURCE_DATE_EPOCH: $SOURCE_DATE_EPOCH"
ls -l "$OUT/u-boot-nodtb.bin" "$OUT/u-boot.dtb"
sha256sum "$OUT/u-boot-nodtb.bin" "$OUT/u-boot.dtb"
