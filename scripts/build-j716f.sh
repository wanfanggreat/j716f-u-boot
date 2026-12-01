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

set -euo pipefail

srctree=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUT=${O:-${1:-${srctree}/build-j716f}}
CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
JOBS=${JOBS:-$(nproc)}

make O="$OUT" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" j716f_defconfig
make O="$OUT" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" -j"$JOBS"

echo
echo "U-Boot for TB-J716F built:"
ls -l "$OUT/u-boot-nodtb.bin" "$OUT/u-boot.dtb"
