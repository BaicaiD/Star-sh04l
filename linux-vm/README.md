# linux-vm —— 在 Linux 构建机上做过的全部操作

> 本文件只记录**发生在 Linux 侧**的事。Windows 侧的编排见
> [`../windows-host/README.md`](../windows-host/README.md)，手机上跑的见
> [`../device/README.md`](../device/README.md)。
>
> 每个阶段对应的具体脚本在 [`tasks/`](tasks/)，逐条索引见 [`TASKS.md`](TASKS.md)。
> 所有脚本都是通过 `remote.ps1` 以 `bash -s` 执行的，因此**没有依赖任何交互式 shell 状态**，
> 单独在 Linux 上 `bash tasks/xxx.sh` 也能跑。

---

## 0. 机器与目录

| 项 | 值 |
|---|---|
| 主机 | `ricewine@192.168.159.128:22`（Ubuntu 22.04，12 核 / 15 GB） |
| 认证 | `windows-host` 侧 `ssh -i .dsh-ssh/sh04l_kbuild_key`（私钥**不入库**） |
| 源码归档 | `~/File/SH-04L_030000.tar.gz`（211 MB，83,527 条目） |

```
~/kbuild/
├── src/SH-04L_030000/LINUX/android/kernel/msm-4.14/   # 只解出 kernel 子树（1,010 MB）
├── out/                                              # 内核构建输出
├── boot/kernel.elf                                   # 设备内核 ELF（vmlinux-to-elf 生成，125,751 符号）
├── boot/device_syms.txt                              # 由上面导出的符号表
├── qemu-out/vmlinux                                  # QEMU 用的主线 4.14.190
├── lab/                                              # QEMU lab：Image + initramfs.cpio.gz + root/
├── tools/qemu/usr/bin/qemu-system-aarch64            # apt-get download + dpkg-deb -x 解出来的
└── tools/gdbm/usr/bin/gdb-multiarch                  # 同上（系统 gdb 读不了 aarch64）
```

> 工具是**解包**安装的（`apt-get download pkg && dpkg-deb -x pkg tools/`），
> 因为构建机没有 sudo。用的时候要带 `LD_LIBRARY_PATH`。

---

## 1. 阶段日志

### P1 · 源码侦察与首次构建（`10`–`16`）

```bash
tar xzf ~/File/SH-04L_030000.tar.gz --wildcards '*/kernel/*'   # 只解 kernel 子树
grep -E 'VERSION|PATCHLEVEL|SUBLEVEL' kernel/msm-4.14/Makefile  # → 4.14.190
ls kernel/msm-4.14/arch/arm64/configs/vendor/kars_defconfig      # Kars = SM8150 AQUOS R3
```

**发现**：归档里没有 `build/`、`prebuilts/`，跑不了 `Android.mk`，只能脱离 AOSP 直接 `make`。

### P2 · 模块签名证书（`17`–`19`）

Sharp 的 `.config` 指向 `build/target/product/security/verity.pk8`，该目录不在归档里
（私钥本来也不可能随源码发布）。→ 生成自签密钥，走 `CONFIG_MODULE_SIG_KEY` / `SYSTEM_TRUSTED_KEYS`。

### P3 · 编译与链接错误修复（`20`–`33`）

按出现顺序修了 6 处（详见 [`../docs/04-kernel-build-notes.md`](../docs/04-kernel-build-notes.md)）：

| # | 改动 | 原因 |
|---|---|---|
| 1 | 新建 `include/sharp/shaudio_sdm845.h`（仅 include guard） | Sharp 漏发该头文件 |
| 2 | `CC=aarch64-linux-gnu-gcc` | 绕过 `scripts/gcc-wrapper.py`（python2，把**任何** warning 变 error） |
| 3 | `KCFLAGS=-fcommon` | 这棵树依赖 COMMON 符号合并，GCC 10+ 默认 `-fno-common` |
| 4 | `CONFIG_MODVERSIONS=n` | 目标文件里有 `WEAK UND` 的 `__crc_*`，`ld -shared` 对 32 位绝对重定位报错 |
| 5 | 自签 `MODULE_SIG_KEY` / `SYSTEM_TRUSTED_KEYS` | 见 P2 |
| 6 | `arch/arm64/kernel/vmlinux.lds.S`：把 `RTIC_BSS` 移回 `__bss_start..__bss_stop`，删末尾重复 `.bss` | 原写法让 RTIC bss 落在 `_end` 之后，head.S 不清零它，且触发 `R_AARCH64_ADR_PREL_PG_HI21` 截断 |

```bash
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
K=~/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14
make -C $K O=~/kbuild/out vendor/kars_defconfig
make -C $K O=~/kbuild/out CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon -j12 Image.gz
```

产物：`vmlinux`（289 MB，带 DWARF）、`System.map`、`Image`、`Image.gz`、`kars_built.config`。
版本串 `4.14.190-perf ... #4 SMP PREEMPT`。

### P4 · Image / DTB / DTBO 打包（`34`–`43`）

`arch/arm64/boot/dts/qcom/sharp-sm8150-kars-mtp-overlay.dts` 是 `/plugin/` 形式，
依赖 base dtb 符号，只能由 Android 构建系统的 `dtbo-base` 机制合成；
in-tree 单编 dtc 报 `pm8150.dtsi:21 &spmi_bus syntax error`。
→ **放弃 in-tree dtbo，复用设备 stock dtbo。**

### P5 · 与上游 4.14.190 逐函数比对（`50`–`53`）

```bash
# 把设备源码与上游 kernel.org v4.14.190 对比
diff -u upstream/kernel/locking/rtmutex.c        device/kernel/msm-4.14/kernel/locking/rtmutex.c        # → 0
diff -u upstream/kernel/locking/rtmutex_common.h device/kernel/msm-4.14/kernel/locking/rtmutex_common.h # → 0
diff -u upstream/include/linux/rtmutex.h         device/kernel/msm-4.14/include/linux/rtmutex.h         # → 0
diff -u upstream/kernel/futex.c                  device/kernel/msm-4.14/kernel/futex.c                  # → 0
```
`__sched_setscheduler`（239 行）、`rt_mutex_setprio`（117 行）逐函数对比也完全一致。

**结论：厂商没有改 PI 代码，别处的 4.14.190 结论可以 1:1 搬过来。**

### P6 · QEMU 实验环境搭建（`60`–`69`）

```bash
# 主线 4.14.190（与设备偏移不同，只用来做控制流实验）
~/kbuild/tools/qemu/usr/bin/qemu-system-aarch64 \
  -M virt -cpu cortex-a72 -smp 2 -m 1G \
  -kernel ~/kbuild/lab/Image -initrd ~/kbuild/lab/initramfs.cpio.gz \
  -append 'console=ttyAMA0 panic=-1' -nographic -nic none -s -S
```

### P7 · QEMU 上的链行为实验（`70`–`85`）

`exp1..exp4`、`locked`、`trigger`、`l3`、`checks`、`cross`、`cprobe`、`l3cross`
—— 用 `qemu-lab/*.gdb` 在 `rt_mutex_adjust_prio_chain` 上打点，确认 L1/L2/L3 三档
在**主线内核**上都能按源码预期退出（L1/L2 在 `rtmutex.c:600` 返回 0，L3 走到
`rt_mutex_dequeue_pi`）。记录见 [`qemu-lab/FINDINGS.md`](qemu-lab/FINDINGS.md)。

> QEMU 的 `task_struct` 偏移比设备小：`pi_lock 0x714`（设备 `0x8c4`）、
> `pi_blocked_on 0x740`（设备 `0x8e8`）。**不能跨内核套用寄存器语义**：
> QEMU 版链用 `x27` 存 `waiter->lock`，设备版用 `x24` 存 `next_lock`。

### P8 · 从设备 boot 分区恢复符号表（`90`–`99`）

`/proc/kallsyms` 对 shell 返回全 0（`kptr_restrict`），这是唯一途径：

```bash
# 1. 从设备拉 boot_b（96 MB，Android boot v2）
# 2. 拆出 kernel（41.8 MB 原始 arm64 Image，"ARMd" 魔数）
# 3. 转成带符号的 ELF
vmlinux-to-elf kernel.elf ...   # → 125,751 个符号，基址 0xffffff8008080000
```

**关键符号（未加 slide）**

```
_stext                     0xffffff8008080800
_etext                     0xffffff8009400000   (offset 0x1380000)
_raw_spin_trylock          0xffffff8009256458
_raw_spin_lock_irq         0xffffff80092565c0
_raw_spin_unlock_irq       0xffffff80092566e0
rt_mutex_adjust_pi         0xffffff800813b7e0
rt_mutex_adjust_prio_chain 0xffffff800813b890
do_futex                   0xffffff8008177018
SyS_futex                  0xffffff800817ae08
SyS_sendmsg                0xffffff8008f773e8   (直接调 ___sys_sendmsg)
___sys_sendmsg             0xffffff8008f77110
```

### P9 · 内核栈几何测量（`100`–`120`）

这一阶段的目标是**算出每个 syscall 的缓冲区落在内核栈的哪个地址**，逐个用反汇编核对：

| syscall | 帧链 | 缓冲区 | 落点（T = 栈顶） |
|---|---|---|---|
| `sendmsg` | SyS `0x90` → `___sys_sendmsg` `0x190` | `ctl = sp+0x10` | **T-0x350** |
| | | `iovstack = sp+0x38` | T-0x328 |
| | | `address = sp+0xb8` | **T-0x2a8** |
| `pselect6` | SyS `0xa0` → `core_sys_select` `0x1c0` | `stack_fds = sp+0x50` | **T-0x190**（勘误，见 docs/README §勘误 #1） |
| `ppoll` | SyS `0x90` → `do_sys_poll` `0x400` | `stack_pps` | T-0x570 |
| `writev` | SyS `0x10` → `do_writev` `0x50` → `vfs_writev` `0xf0` | `iovstack` | ≈T-0x250 |
| `adjtimex` | 单帧 `0x120` | `timex` | T-0x258 |
| `futex` WAIT_REQUEUE_PI | SyS `0x70` → `do_futex` `0x1f0` | `waiter = sp+0xd0` | **T-0x2d0** |
| `futex` LOCK_PI | `do_futex` → `futex_lock_pi` `0x190` | `rt_waiter = sp+0x80` | T-0x4b0 |

`el0_svc` 入口帧恒为 `0x140`（异常向量里全是 `sub sp,sp,#0x140`）。

反汇编佐证：

```asm
___sys_sendmsg+0x100: add x23, sp, #0x10     ; ctl_buf
___sys_sendmsg+0x188: bl  __arch_copy_from_user
```

### P10 · 偏移填充与 QEMU lab（`121`–`126`）

`fill_from_kallsyms.py` / `gen_target_h.py` / `fill_symbols.py` / `compare_kallsyms.py`
把符号表灌进 `targets/sh04l/target.h`，并交叉校验设备与参考 config 的符号一致性。

### P11 · 最小 QEMU 内核与多架构 gdb（`127`–`143`）

`make tinyconfig` + 手工打开 `FUTEX`/`FUTEX_PI`/`DEBUG_RT_MUTEXES` 编最小内核，
打包 initramfs，用 `gdb-multiarch` 连接。**踩到的坑：**

| 坑 | 现象 | 修法 |
|---|---|---|
| QEMU 缺 `efi-virtio.rom` | 启动直接报错 | 加 `-nic none` |
| initramfs 打包目录层级错 | `/init` 找不到 | **进 `root/` 里面**打包：`find . -print0 \| cpio --null -ov --format=newc` |
| `init` 写成 shell 脚本 | 内核 panic（无 `/bin/sh`） | `init` 必须是**静态链接的 ELF** |
| 系统 `gdb` | `cannot access memory` / 读不了 aarch64 | `apt-get download gdb-multiarch && dpkg-deb -x` 装到 `~/kbuild/tools/gdbm` |

### P12 · 设备侧偏移与 ashmem 校验（`144`–`149`）

针对真机符号表逐项核对 exploit 里用到的常量，逐个与设备 `kernel.elf` 比对：

- `145_verify_off` / `146_dump`：符号偏移核对
- `147_verify_ashmem` / `148_allashmem`：**每一个** `ashmem_*` 函数指针与 `ashmem_misc` 的核对
  → 由此发现 `ASHMEM_FOPS_OFF` 错了 `0x1800`（`0x1796b08` 实际指到 `gsi_rst_stats_ops+0x20`），
  正确值 **`0x1795308`**
- `149_state`：设备状态快照

全部核对通过的常量见 [`../docs/01-verified-data.md`](../docs/01-verified-data.md)：

```
INIT_CRED 0x25ade40   ASHMEM_MISC 0x26e10f8   SELINUX_ENFORCING 0x2822308
INIT_TASK 0x259cb80   ROOT_TASK_GROUP 0x27e7e80   SYSCTL_BOOTID 0x2893e40
LOGGERS_0_1 0x25926e0   NFULNL_LOGGER 0x25927c0
```

### P13 · pselect 帧几何反汇编（`150`–`151`）

本轮新增，**推翻了早期文档里 pselect 的 `T-0x350`**：

```bash
gdb-multiarch -batch -q -ex "file ~/kbuild/boot/kernel.elf" \
  -ex "disassemble sys_pselect6" -ex "disassemble core_sys_select" \
  -ex "disassemble sys_futex"    -ex "disassemble do_futex"
```

```
sys_pselect6        sub sp, sp, #0xa0        ; 直接 bl core_sys_select，无中间层
core_sys_select     sub sp, sp, #0x1c0
                    add x21, sp, #0x50       ; stack_fds
sys_futex           sub sp, sp, #0x70
do_futex            sub sp, sp, #0x1f0 ; add x29, sp, #0x190 ; waiter = sp+0xd0
```

结论见 [`../docs/03-pselect-cannot-reach-waiter.md`](../docs/03-pselect-cannot-reach-waiter.md)。

---

## 2. 常用命令速查

```bash
# ---- 内核 ----
make -C $K O=~/kbuild/out CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon -j12 Image.gz

# ---- 反汇编（设备内核）----
G=~/kbuild/tools/gdbm/usr/bin/gdb-multiarch
$G -batch -q -ex "file ~/kbuild/boot/kernel.elf" -ex "info address rt_mutex_adjust_pi"
$G -batch -q -ex "file ~/kbuild/boot/kernel.elf" -ex "disassemble core_sys_select"

# ---- 符号导出 ----
nm -n ~/kbuild/boot/kernel.elf | awk '$2 ~ /[TtDdBb]/' > ~/kbuild/boot/device_syms.txt

# ---- initramfs（注意：必须进 root/ 里面打包）----
cd ~/kbuild/lab/root && find . -print0 | cpio --null -ov --format=newc | gzip -9 > ../initramfs.cpio.gz

# ---- QEMU ----
~/kbuild/tools/qemu/usr/bin/qemu-system-aarch64 \
  -M virt -cpu cortex-a72 -smp 2 -m 1G -kernel ~/kbuild/lab/Image \
  -initrd ~/kbuild/lab/initramfs.cpio.gz \
  -append 'console=ttyAMA0 nokaslr panic=-1' -nographic -nic none -s -S
```

---

## 3. 踩过的坑（Linux 侧专属）

| # | 坑 | 现象 | 修法 |
|---|---|---|---|
| 1 | `scripts/gcc-wrapper.py`（python2） | 任何 warning 都变 error，GCC 11 下必炸 | `CC=aarch64-linux-gnu-gcc` 绕过 |
| 2 | GCC 10+ 默认 `-fno-common` | 大量重复符号链接错误 | `KCFLAGS=-fcommon` |
| 3 | `CONFIG_MODVERSIONS=y` + `ld -shared` | `R_AARCH64_ABS32` 重定位对未定义符号报错 | 关掉 |
| 4 | QEMU 缺 `efi-virtio.rom` | 启动失败 | 加 `-nic none` |
| 5 | initramfs 打包目录层级 | `/init` 找不到 | 进 `root/` 里 `find .` 打包 |
| 6 | `init` 是 shell 脚本 | 无 `/bin/sh` → panic | `init` 用**静态 ELF** |
| 7 | 系统 `gdb` | 读不了 aarch64 | 解包 `gdb-multiarch`，带 `LD_LIBRARY_PATH` |
| 8 | in-tree dtc 编 overlay dts | `&spmi_bus syntax error` | 放弃，复用 stock dtbo |
| 9 | `kallsyms` 对 shell 全 0 | 拿不到符号 | 从 boot 分区离线恢复（P8） |

---

## 4. 复现顺序

1. P1 → P3：解源码、打 6 处补丁、编出 `Image.gz`
2. P8：从自己设备的 boot 分区恢复符号表（**必须用自己的 boot 镜像**）
3. P10：`fill_from_kallsyms.py` 生成 `targets/sh04l/target.h`
4. P12：逐项核对常量（尤其 `ASHMEM_FOPS_OFF`）
5. P13：核对栈几何
6. 然后才轮到 `../exploit/` 的编译与真机实验
