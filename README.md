# U-Boot for Lenovo Xiaoxin Pad Pro 2021 (TB-J716F)

This tree contains the Linux-only U-Boot branch for the Lenovo Xiaoxin
Pad Pro 2021 (TB-J716F, `p11_pro_plus`, Qualcomm Snapdragon 870 /
SM8250-AC). It is based on upstream U-Boot v2026.10 and adds the
`j716f_defconfig` board port.

The supported boot chain is **stock Qualcomm ABL -> U-Boot -> mainline
Linux**. U-Boot provides:

- chain-loading from the stock ABL bootloader;
- booting the mainline Linux kernel and initramfs from `/boot/j716f`;
- selecting between the current and previous Linux release;
- the boot menu (`Linux`, `Linux (previous)`, `Reset device`,
  `Power off`);
- UART12 serial console for debugging.

Android is not booted by U-Boot. Android mode is started by restoring a
stock Android `boot_a` image through ABL fastbootd with the separate
deployment tooling. Recovery and U-Boot Fastboot/ACM gadgets are not
part of the production configuration.

Build from the top of this tree with an aarch64 cross compiler on
`PATH`:

    CROSS_COMPILE=aarch64-linux-gnu- ./scripts/build-j716f.sh [output-dir]

or directly:

    make O=build-j716f ARCH=arm CROSS_COMPILE=aarch64-linux-gnu- j716f_defconfig
    make O=build-j716f ARCH=arm CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc)

The helper script fixes `SOURCE_DATE_EPOCH`, `TZ` and `LC_ALL`, so a
clean rebuild of the same commit produces identical `u-boot-nodtb.bin`
and `u-boot.dtb`. It also prints the source commit, compiler version and
the SHA-256 of both outputs.

Packaging into an Android boot image, flashing and rollback, the boot
flow, the default environment, the configuration scope, known
limitations, the historical experiment record and the test record are
documented in
[doc/board/qualcomm/j716f.rst](doc/board/qualcomm/j716f.rst).
The cleanup baseline audit is in
[doc/board/qualcomm/J716F-CLEANUP-AUDIT.md](doc/board/qualcomm/J716F-CLEANUP-AUDIT.md).

The top-level `README` file is upstream U-Boot's generic documentation;
it is not specific to this board.
