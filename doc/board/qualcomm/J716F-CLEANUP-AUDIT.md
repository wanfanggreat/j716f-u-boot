# TB-J716F U-Boot Cleanup Audit

Date: 2026-12-18

## Repository baseline

| Location | Branch / HEAD | Work tree |
| --- | --- | --- |
| Windows main checkout | `dev` at `68e9e89c44a` (2 commits ahead of `origin/dev`) | clean |
| GitHub `origin/dev` | `c6a4c7b7d1b58d53e51b0ec050ce50fff2c05a7e` | n/a |
| NixOS build remote `build/dev` | `c6a4c7b7d1b58d53e51b0ec050ce50fff2c05a7e` | n/a |
| NixOS shared source checkout | detached at `a8e249ca14a` (from another feature branch) | clean |

The two Windows commits after the requested GitHub baseline are:

- `658f564620f` `docs(j716f): document the Orca development workflow`
- `68e9e89c44a` `fix(j716f): build from the script source tree`

They are kept for the final cleanup and sync. The NixOS shared checkout
must be moved to the final `dev` commit by the cleanup build.

## Files reviewed

- `README.md`
- `doc/board/qualcomm/j716f.rst`
- `board/qualcomm/j716f.env`
- `configs/j716f_defconfig`
- `scripts/build-j716f.sh`
- `arch/arm/dts/sm8250-lenovo-j716f-u-boot.dtsi`
- `arch/arm/mach-snapdragon/board.c` and `arch/arm/mach-snapdragon/Kconfig`
- J716F references across `board/`, `configs/`, `doc/`, `scripts/`,
  `arch/arm/dts/` and `dts/upstream/`

## Production tree findings

- No J716F-specific diagnostic C code exists on `dev`.
  `arch/arm/mach-snapdragon/board.c` only contains the upstream
  `#ifdef DEBUG` print in `build_mem_map()`.
- `CONFIG_OF_LIBFDT_OVERLAY` is required in production because ABL applies
  the `dtbo_a` overlay to the DTB handed to U-Boot.
- Remaining non-production entries are in the default environment only:
  `boot_android`, `boot_recovery`, `j716f_android`, `android_addr_r`,
  `vendor_boot_addr_r`, `fastboot_addr_r`, `fastboot`, `serial_gadget`,
  the Fastboot / USB serial console / U-Boot console / Storage info menu
  entries, and `setenv board p11_pro_plus` (used only by the Fastboot
  `product` getvar).
- `arch/arm/dts/sm8250-lenovo-j716f-u-boot.dtsi` still forces
  `j716f_usb1` to peripheral mode for the removed gadget; the override
  is dead configuration once the USB stack is removed.
- `board/qualcomm/j716f.env` still uses the verified Linux boot command
  (`current`/`previous`, `vmlinuz`, `initramfs.img`, `dtb`,
  `booti ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}`).
  It must not be rewritten beyond removing the non-Linux entries and
  variables.

## Diagnostic code present only on `exp/m76-diag-20261202`

The experiment branch is based on `73dd2bb88a0` and has five unique
commits. Relative to `dev`, the diagnostic-only additions are:

| File | Change | Purpose |
| --- | --- | --- |
| `arch/arm/mach-snapdragon/Kconfig` | `J716F_DIAG_EARLY_RESET`, `J716F_DIAG_TEXT_OFFSET_ZERO`, conditional `LNX_KRNL_IMG_TEXT_OFFSET_BASE` default | experimental Kconfig knobs |
| `arch/arm/mach-snapdragon/board.c` | 3 s `mdelay()` plus direct PSCI `SYSTEM_RESET` in `board_fdt_blob_setup()` | ABL handoff checkpoint |
| `board/qualcomm/j716f-diag-dtbsym.config` | `CONFIG_OF_LIBFDT_OVERLAY=y` fragment | early overlay experiment |
| `board/qualcomm/j716f-diag-e2reset.config` | `CONFIG_OF_LIBFDT_OVERLAY=y` plus `CONFIG_J716F_DIAG_EARLY_RESET=y` | handoff checkpoint fragment |
| `board/qualcomm/j716f-diag-nouart.config` | `# CONFIG_DEBUG_UART is not set` fragment | early UART isolation |
| `board/qualcomm/j716f-diag-textoff0.config` | `CONFIG_J716F_DIAG_TEXT_OFFSET_ZERO=y` fragment | text_offset experiment |

The remaining experiment-branch differences are not diagnostic code:

- `c9141e64607` enabled `CONFIG_OF_LIBFDT_OVERLAY`, which is already part
  of the production configuration on `dev`.
- `78c6172d856` introduced passing the raw initramfs size to `booti`,
  which is already part of the production environment on `dev`.
- Its older `board/qualcomm/j716f.env` snapshot still contains the
  pre-`bead0cc5d5b` `j716f_rootdev` guess and the pre-`4a56...` recovery
  command; it must not be merged back.

None of these diagnostic files, Kconfig symbols or the early reset code
exist on the production `dev` branch. The experiment branch is not
merged.

## Linux `previous` path contract

`Linux (previous)` must boot `/boot/j716f/linux/previous`, so the Linux
packaging tooling must maintain that link. Verification:

- `j716f-mainline-linux` `origin/feature/dp-altmode-m77-uboot` contains
  the U-Boot layout publisher in
  `packaging/arch/j716f-bootimg/j716f-bootimg.hook` (commits `4d4b4b7`,
  `a7fa10a`).
- The post hook writes
  `/boot/j716f/linux/<release>/{vmlinuz,dtb,initramfs.img}` atomically.
- When `current` moves to a new release, the hook snapshots the old
  release into `/boot/j716f/linux/.rollback/<old>/` (all three files must
  be non-empty) and atomically replaces `previous` with
  `.rollback/<old>`. It replaces `previous` before `current`, keeps two
  rollback snapshots, and leaves `previous` unchanged if snapshotting
  fails.
- `tools/uboot/j716f-prepare-linux-layout` and
  `tests/pacman/test-uboot-publish.sh` cover the same contract.
- The `dev` checkout of `j716f-mainline-linux` still has the older flat
  `/boot/j716f/Image` layout; that checkout is not what the U-Boot device
  layout uses. The menu entry stays, with the contract documented.

## Cleanup scope

1. `board/qualcomm/j716f.env`: keep only Linux, Linux (previous), Reset
   device and Power off; remove Android/Recovery/Fastboot/ACM/U-Boot
   console/Storage info and their variables and the `board` variable.
2. `configs/j716f_defconfig`: drop `CMD_ABOOTIMG`, Fastboot gadget,
   console record, ACM gadget, unused USB/DWC3 and USB PHY drivers and the
   listed debug commands while keeping UFS, PMIC, GPIO, I2C, clock and
   Linux boot drivers.
3. `README.md` and `doc/board/qualcomm/j716f.rst`: move the project
   positioning to Linux-only, archive failed experiments in a separate
   section, and keep historical hardware results distinct from the new
   candidate binary.
4. Build twice from the same commit, compare SHA-256, and package a
   candidate `boot.img` using the existing Android Boot Image v2 layout.
   No flash is performed.
