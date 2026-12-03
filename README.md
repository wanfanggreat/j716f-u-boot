# U-Boot for the Lenovo Xiaoxin Pad Pro 2021 (TB-J716F)

This tree is the U-Boot branch used by the TB-J716F mainline Linux
project. It is based on upstream U-Boot v2026.10 and adds the
`j716f_defconfig` board port for the Lenovo Xiaoxin Pad Pro 2021
(`p11_pro_plus`, Qualcomm Snapdragon 870 / SM8250-AC).

Build, from the top of this tree with an aarch64 cross compiler on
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
flow, the default environment, the verified device status and the
deferred features are documented in
[doc/board/qualcomm/j716f.rst](doc/board/qualcomm/j716f.rst).

The top-level `README` file is upstream U-Boot's generic documentation;
it is not specific to this board.
