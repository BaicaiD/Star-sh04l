# SH-04L (AQUOS R3) — 从 Sharp OSS 源码编译内核

构建机：`ricewine@192.168.159.128`（Ubuntu 22.04，12 核 / 15 GB）
产物已同步到共享目录：`D:\Google\Sharp\SH-04L_030000\android\build-out\`

---

## 1. 源码

| 项 | 值 |
|---|---|
| 归档 | `~/File/SH-04L_030000.tar.gz`，211 MB，83,527 条目 |
| 结构 | `SH-04L_030000/LINUX/android/{kernel,external,libcore,art}` |
| 内核树 | `kernel/msm-4.14`，`VERSION=4 PATCHLEVEL=14 SUBLEVEL=190` |
| 配置 | `arch/arm64/configs/vendor/kars_defconfig`（Kars = SM8150 AQUOS R3） |
| 提取量 | 只解出 `kernel/` 子树，1,010 MB |

注意：归档里**没有** `build/`、`prebuilts/`、`arch/arm64/boot/dts` 之外的 Android 构建系统部分，
所以只能脱离 AOSP 直接用 `make` 编内核，不能走 `Android.mk`。

## 2. 工具链

| | Sharp 原始 | 我们用的 |
|---|---|---|
| 编译器 | Android clang r383902（`build.config.common`） | `aarch64-linux-gnu-gcc 11.4.0` |
| binutils | Android aarch64-linux-android-4.9 | GNU ld 2.38 |
| 原因 | 交叉 clang 不在 OSS 包里 | 系统已装 GCC 交叉工具链 |

所以产物和官方 boot.img 里的内核**不可能逐字节一致**，差在编译器代码生成上；
但结构体布局、Kconfig、符号名是一致的（见第 5 节）。

## 3. 构建命令

```bash
export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-
K=~/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14
OUT=~/kbuild/out

make -C $K O=$OUT vendor/kars_defconfig
make -C $K O=$OUT CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon -j12 Image.gz
```

## 4. 对源码的 6 处改动（全部有据可查）

| # | 文件 / 配置 | 改动 | 原因 |
|---|---|---|---|
| 1 | `include/sharp/shaudio_sdm845.h` | **新建**（仅 include guard） | Sharp 漏发该头文件。使用者只有 `sound/core/control.c` 和 `control_compat.c`，它们需要的 `SM8150_NOTIFIER_*` 已在 `sha_wcd934x_notifier.h`，`snd_ctl_elem_hp_state` 和三个 ioctl 号已在 `uapi/sound/asound.h`。 |
| 2 | 编译参数 | `CC=aarch64-linux-gnu-gcc` | 绕过 `scripts/gcc-wrapper.py`。这个 python2 脚本把**任何** warning 变成 error，而 GCC 11 比 clang 10 严格得多（`-Wformat` 误报）。 |
| 3 | 编译参数 | `KCFLAGS=-fcommon` | clang 10 默认 `-fcommon`，GCC 10+ 默认 `-fno-common`，这棵树依赖 COMMON 符号合并。 |
| 4 | `.config` | `CONFIG_MODVERSIONS` **关闭** | `__crc_gsi_write_channel_scratch` 等在目标文件里是 `WEAK UND`，而 arm64 内核在 `CONFIG_RELOCATABLE=y` 时用 `ld -shared` 链接，32 位绝对重定位对未定义符号直接报错。 |
| 5 | `.config` | `MODULE_SIG_KEY` / `SYSTEM_TRUSTED_KEYS` 改为自生成密钥 | Sharp 指向 `build/target/product/security/verity.pk8`，该目录不在归档里；且私钥本就不可能随源码发布。 |
| 6 | `arch/arm64/kernel/vmlinux.lds.S` | RTIC bss 移回 `__bss_start..__bss_stop`，删除末尾重复的 `.bss` 段 | Sharp 在 `SECTIONS` 末尾另开了同名 `.bss` 只放 `RTIC_BSS`，导致它落在 `_end` 之后、页表区之前：head.S 不清零它，`__bss_stop` 也不覆盖它，且触发 `R_AARCH64_ADR_PREL_PG_HI21` 截断链接错误。 |

第 6 项是本轮唯一需要改代码的地方，原文件已备份为 `vmlinux.lds.S.orig`。

## 5. DWARF 实测的 ABI（对 exploit 有用）

由 `vmlinux`（含 `debug_info`）直接读出，与之前 perf 侧推断完全吻合：

```
struct rt_mutex_waiter (0x50)
  0x00 tree_entry.rb_node / 0x18 pi_tree_entry
  0x30 task   0x38 lock   0x40 prio   0x48 deadline

struct rt_mutex (0x20)
  0x00 wait_lock   0x08 waiters.rb_root   0x10 waiters.rb_leftmost   0x18 owner

struct task_struct (0xf00)
  0x5a0 mm   0x800 cred   0x808 comm   0x8e8 pi_blocked_on
```

## 6. 产物

`build-out/` 下：

| 文件 | 大小 | sha256 |
|---|---|---|
| `vmlinux` | 289 MB | `a5634696…d2c0d97` |
| `System.map` | 5.6 MB | `48d5e610…19484f6` |
| `Image` | 38 MB | `9d796a78…c5e45d2b` |
| `Image.gz` | 16 MB | `8006ddff…e39d1b4` |
| `kars_built.config` | 161 KB | `70c2b1d4…e5e4ad8d1` |

版本串：`Linux version 4.14.190-perf (ricewine@…) (gcc 11.4.0) #4 SMP PREEMPT`

关键配置与设备一致：`KALLSYMS_ALL=y`、`RANDOMIZE_BASE=y`、`ARM64_VA_BITS=39`、
`VMAP_STACK=y`、`ARM64_PAN=y`、`MODULE_SIG_FORCE=y`。

## 7. 距离可刷的 boot.img 还差什么

1. **dtbo**：`arch/arm64/boot/dts/qcom/sharp-sm8150-kars-mtp-overlay.dts` 存在，但它是 `/plugin/`
   形式，依赖 base dtb 的符号，只能由 Android 构建系统的 `dtbo-base` 机制合成。
   in-tree dtc 单独编译会报 `pm8150.dtsi:21 &spmi_bus syntax error`。→ **复用设备上的 stock dtbo**。
2. **ramdisk**：stock boot.img 里自带，用 `magiskboot` 拆出来原样保留即可。
3. **boot.img 打包参数**：header version、cmdline、page size、`--os_version` / `--os_patch_level`，
   必须与 stock 完全一致，否则 bootloader 拒绝。
4. **AVB / vbmeta 签名**：这是真正的拦路虎。boot 分区若启用 AVB 校验，改内核后必须重签 vbmeta，
   而签名链的根在设备里（RSA-4096 + OEM key），拿不到。
   → 需要确认 SH-04L 的 bootloader 是否可解锁、以及是否 `--disable-verity --disable-verification` 可用。
