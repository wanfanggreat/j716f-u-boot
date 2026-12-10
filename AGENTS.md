# TB-J716F U-Boot 开发规范

本仓库用于 Lenovo TB-J716F（Xiaoxin Pad Pro 2021，`p11_pro_plus`，SM8250-AC）的 U-Boot 开发。每个 Worktree 从仓库根目录读取本文件。

## 机器与 Orca 分工

- Windows 负责开发、提交、向构建仓库推送、拉取产物和实机测试。U-Boot 交叉编译统一在 NixOS 上使用 `~/build/bin/build-uboot.sh`。NixOS 从本机裸仓库取源码，GitHub 推送在 Windows 进行。
- Coordinator 为各任务分配独立 Orca Worktree 和分支，安排 NixOS 构建顺序，审核、整合改动，并记录任务的完整提交 SHA、产物目录名和验证结果。每个产物目录由一方拉取，其余参与者复用校验通过的文件。
- Worker 在自己的 Worktree 开发和提交，只显式推送自己的分支到 `build`。经 Coordinator 排期后可触发指定 SHA 的构建，并回报分支、完整 SHA、构建返回的目录名和校验结果。Worker 可执行主机侧 dry-run。涉及平板的任何操作由 Coordinator 安排给同一时段的唯一操作者。
- Windows 的共享根目录由 Coordinator 提供。该目录下的 `tools/`、`scripts/`、`artifacts/` 供所有 Worktree 共用。主检出旁的本机 `AGENTS.md` 记录共享目录、SSH 配置和历史产物位置。Orca Worktree 的位置由 Orca 管理。源码仓自带的 `tools/`、`scripts/` 属于 U-Boot，修改共享工具前先确认改动范围。

## 构建与同步

在 Worker Worktree 的 Git Bash 中执行以下命令。先将 `WORK` 设为 Windows 共享根目录的 Git Bash 路径。`build` 是 NixOS 裸仓库的 Git remote，`nixos` 是 Windows 本机的 SSH 别名。

```bash
branch=$(git branch --show-current)
sha=$(git rev-parse HEAD)
test -n "$branch" && git push build "$sha:refs/heads/$branch" &&
    ssh nixos "~/build/bin/build-uboot.sh $sha"

# 将产物目录名设置为构建成功时返回的目录末段
artifact='将此占位符替换为目录名'
bash "$WORK/scripts/pull.sh" "$artifact" "$sha"
```

- `build-uboot.sh` 接受分支、tag 或 SHA。Worker 推送后用完整 SHA 构建，避免分支在排队期间变化。裸仓默认分支为 `dev`，构建依赖上游 tags 生成版本串。
- NixOS 在锁内更新共享源码检出并串行编译、打包。产物按 UTC 时间和短 SHA 命名，完整 SHA 写入 `build-identity.txt`。`latest` 指向最近一次成功构建，仅供人工查看或无参拉取。任务取件使用返回的确切目录和预期完整 SHA。`pull.sh` 支持续传并检查 `SHA256SUMS`；校验失败的产物不得使用。
- `SOURCE_DATE_EPOCH` 默认取提交时间，`TZ=UTC`、`LC_ALL=C`。同一源码、工具链和环境可复现。NixOS 环境由 `~/build/env/uboot/shell.nix` 提供，首次取工具链可能较慢，`gnutls` 是 `mkeficapsule` 的主机依赖。当前交叉 GCC 为 16.2.0，历史 M76-final 使用 Ubuntu 24.04 GCC 13.3.0。需要精确复刻历史二进制时使用对应的 Ubuntu 24.04 工具链环境。版本串随提交和 tags 变化。
- `boot.img` 固定为 header v2、页大小 4096、base `0x00000000`、kernel 偏移 `0x8000`、DTB 偏移 `0x1f00000`、`j716f_payload=uboot`、AVB SHA-256/`NONE` 和固定 salt，总长 100,663,296 字节。保留 `build-identity.txt`、`build.log`、`boot.img.json`、`SHA256SUMS` 原样供审计。共享工具通过 `tools/bin/python3` 调用 Windows Python，需在 Git Bash 中使用。

## 实机刷写与回滚

- 写入前必须取得用户明确确认，并保留上一份可用的 `boot.img` 及其 SHA-256。只有 ABL fastbootd 可以写 `boot_a`，U-Boot 的 fastboot gadget 只用于调试。禁止 `fastboot --set-active`、写 slot b、写 `dtbo_a`、`fastboot erase`、`fastboot boot` 及通过 fastboot 写内核 payload。内核更新走设备内 `pacman` 和 `mkinitcpio`。
- 先执行 `bash "$WORK/scripts/flash.sh" "$WORK/artifacts/$artifact/boot.img" --dry-run`。默认执行主机侧镜像检查。Coordinator 安排只读设备检查时，在设备已进入 ABL fastbootd 后显式加 `--serial`。可通过 `adb reboot fastboot` 进入 ABL fastbootd，由当班操作者执行。
- 校验包括镜像 SHA-256、header、AVB、cmdline 和负载格式，以及设备的 `is-userspace=yes`、`current-slot=a`、`product=p11_pro_plus`、`unlocked=yes`、`partition-size:boot_a=0x6000000` 和电量至少 25%。实刷在用户授权后使用相同脚本和产物路径，去掉 `--dry-run`。
- 部署工具保存最近两次写入的镜像、检查记录和状态，默认在本机 `~/.j716f/arch-kernel/uboot/`。仅在 fastbootd 不可达时按板级文档走 9008/QFIL 救援流程。

## 代码与提交

- 遵循 U-Boot 上游 C 风格、tab 缩进和 `checkpatch` 约定。通过 defconfig 和 DTS 表达配置，不手改生成的 `.config`。
- 使用英文祈使句和 `feat(j716f):`、`fix(j716f):`、`docs(j716f):`、`config(j716f):` 等前缀。每个提交聚焦一件事，文档和代码改动尽量拆分。
- 不提交二进制、构建目录、`artifacts/`、本机专用的绝对路径、私有 SSH 地址或凭据。
- 板级文档以 `doc/board/qualcomm/j716f.rst` 为准，仓库定位和通用构建入口见 `README.md`。构建主机的脚本和 Nix shell 文件记录当前环境，本机工作区指令记录历史 M76-final 的比对材料位置。
