# kagerou-sh04l-port

把 [Kagerou](https://github.com/hsh114514/Kagerou) 的 CVE-2026-43499（futex PI `rt_mutex_waiter` UAF）利用链移植到
**Sharp AQUOS R3 SH-04L**（SM8150 / Kars，`4.14.190-perf`，Android 11，SELinux Enforcing）的研究仓库。

> 目标：**临时 root → SELinux Permissive → 加载 KernelSU LKM**。
> 当前状态：**未打通**。载体（写原语的前半段）已验证可用；PI 链在真机上活锁，写原语尚未触发。

---

## 状态一览

| 环节 | 状态 | 证据 |
|---|---|---|
| 从 Sharp OSS 源码编出设备内核 | ✅ | `Image.gz` / `vmlinux` / `System.map`，见 [04-kernel-build-notes](docs/04-kernel-build-notes.md) |
| 设备内核符号表（125,751 个符号） | ✅ | `boot_b_4.bin` → `vmlinux-to-elf`，基址 `0xffffff8008080000` |
| 设备 PI/futex 代码 == 上游 v4.14.190 | ✅ | `rtmutex.c` / `rtmutex_common.h` / `futex.c` `diff = 0` |
| `task_struct` / `rt_mutex` / `rt_mutex_waiter` 偏移 | ✅ | DWARF + 真机 perf 寄存器双向确认 |
| 内核栈几何（各 syscall 的帧与缓冲区落点） | ✅ | 设备内核反汇编 |
| **`sendmsg` 载体能精确写中 `waiter->lock`** | ✅ | `x24 == fl`，三种落点全部实测吻合 |
| `pselect` 载体 | ❌ **结构性不可用** | 帧深 `T-0x190`，够不到 `T-0x2a0`，差 `0x160`（见下） |
| PI 链在真机上干净返回（L1） | ❌ | 自旋/活锁 → 约 25–35 s 后看门狗重启 |
| `rb_erase` 写原语（L3） | ❌ | 未触发 |
| cred 提权 / Permissive / KernelSU | ❌ | 未开始 |

---

## 三条必须先知道的硬结论

### 1. 厂商没有改 PI 代码

设备内核的 `kernel/locking/rtmutex.c`、`rtmutex_common.h`、`include/linux/rtmutex.h`、`kernel/futex.c`
与上游 v4.14.190 **逐字节相同**，`__sched_setscheduler`（239 行）、`rt_mutex_setprio`（117 行）也完全一致。
所以在别的 4.14.190 上得到的链行为可以 1:1 搬过来。

### 2. `pselect` 载体在这台机器上够不到 waiter —— A 树路线不可行

这是本仓库最新、也最关键的结论，**推翻了早期文档里的 `pselect6: stack_fds = T-0x350`**：

```
sys_pselect6        帧 0xa0  ──直接 bl──>  core_sys_select  帧 0x1c0
core_sys_select:    add x21, sp, #0x50        → stack_fds = sp+0x50

sp(core_sys_select) = T-0x1e0      (T = el0_svc 之前的 sp = 栈顶)
stack_fds           = T-0x190
fds.ex  落在        = T-0x140      ← init_task / fake_lock / prio 写在这里
pselect 能写的最低   = T-0x1d8      (stp x28,x26,[sp,#8])

而 futex waiter 在  T-0x2d0，waiter->task = T-0x2a0
                                        ↑ 需要写到这里
偏差 0x160，且 waiter 比 core_sys_select 整个帧更深
```

waiter 在 `core_sys_select` 的**帧之下**，无论怎么调 `n`（只改 `size`，只会让 in/out/ex 往高地址走）
都不可能写到 waiter。完整推导见
[03-pselect-cannot-reach-waiter](docs/03-pselect-cannot-reach-waiter.md)。

**这条也被实验反证过**：把 `waiter->lock` 换成非规范地址 `0xdead000000000000` 后，
如果链真的走到了 `raw_spin_trylock(&lock->wait_lock)`，应该是立刻页错误 panic；
实测仍是那个 ~25 s 的看门狗重启 —— 说明**链从未解引用我们布置的锁**。

### 3. 真机上的失败是**活锁**，不是内存破坏

不是 oops，而是链卡住 → 软锁死检测器约 20 s 后 panic → 重启。
所以：

- 不能用"崩了/没崩"当判据，要用**重启延迟**当判据（<2 s = 立刻 panic = 真走到了；~25 s = 看门狗）
- 早期 A/B 采样"第一次 trylock 永远成功、第二次永远失败"也指向同一个方向：
  **票锁第一次 trylock 把 `next += 0x10000` 之后没有配对的 unlock 把 `owner` 也推进**，
  第二次 trylock 必然失败并回到 retry 循环。

---

## 仓库结构

```
kagerou-sh04l-port/
├── README.md                  ← 本文件
├── LICENSE                    ← GPL-3.0（继承自 Kagerou）
├── docs/                      ← 文档（已验证数据、推导、勘误）
│   ├── 01-verified-data.md        ★ 已验证数据总表（唯一权威来源）
│   ├── 02-progress-summary.md     ← 进度总结（含 L1/L2/L3 定义）
│   ├── 03-pselect-cannot-reach-waiter.md  ★ pselect 不可用的推导
│   ├── 04-kernel-build-notes.md   ← 内核编译的 6 处改动
│   ├── 05-kagerou-analysis.md     ← 上游 Kagerou 实现分析
│   ├── 06-kagerou-implementation.md ← 上游实现细节（长文）
│   ├── 07-offsets.md              ← 设备符号偏移
│   └── 08-task_struct_offsets.h   ← 偏移头文件
├── linux-vm/                  ← 在 Linux 构建机上做的**全部操作**
│   ├── README.md                  ★ 操作日志（按阶段）
│   ├── TASKS.md                   ← 127 个脚本的逐条索引
│   ├── tasks/                     ← 全部 bash 脚本（127 个）
│   └── qemu-lab/                  ← QEMU 实验环境（脚本/gdb/探针）
├── windows-host/              ← Windows 侧的编排
│   ├── README.md
│   ├── remote.ps1 / ssh-remote.ps1 ← 把本地脚本 base64 后喂给远端 bash
│   └── build.ps1 / buildB.ps1      ← zig 交叉编译 exploit（A 树 / B 树）
├── device/                    ← 在手机上执行的脚本
│   ├── README.md
│   └── device_probe.sh, poll.sh, threads.sh, ghostlock_fill.txt
└── exploit/
    ├── README.md
    ├── build.sh               ← Linux 侧交叉编译入口（zig / musl-gcc）
    ├── a-tree/                ← A 树：pselect 载体 + 页内 fake_lock/waiter/fops
    ├── b-tree/                ← B 树：sendmsg 载体 + 栈内假锁（变量隔离实验）
    └── tools/                 ← 偏移/符号辅助脚本
```

> **A 树 vs B 树**：A 树是上游 Kagerou 的真实路线（页内 fake lock + `pselect` 把
> `task`/`lock`/`prio` 写进**已被弃用但未清零**的栈 waiter）。B 树是为了做变量隔离
> 拆出来的最小分支（只用 `sendmsg` 写栈）。**结论是 B 树的路子是对的**：
> `sendmsg` 的帧（`ctl = T-0x350`、`iovstack = T-0x328`、`address = T-0x2a8`）
> 确实覆盖 waiter 的 `task/lock/prio`，而 `pselect` 不覆盖。

---

## 快速开始

### 0. 一键上传到 GitHub

仓库已经 `git init` 并提交好（`main` 分支，2 个 commit），只需补一个 remote：

```powershell
cd windows-host
powershell -NoProfile -ExecutionPolicy Bypass -File .\push.ps1 `
  -Remote https://github.com/<你的账号>/kagerou-sh04l-port.git
```

或者手动：

```bash
git remote add origin https://github.com/<你的账号>/kagerou-sh04l-port.git
git push -u origin main
```

> 入库体积约 **1.2 MB / 314 个文件**。`vmlinux`、`Image`、`808sh_kallsyms.txt`
> 等大文件、以及 `.dsh-ssh/` 私钥都已被 `.gitignore` 排除。

### 1. 编译 exploit（Windows + zig）

```powershell
# A 树
cd windows-host
powershell -File build.ps1 -SkipSo
# → out/ghostlock-808sh
```

等价地在 Linux 上：安装 `zig` 或 `clang`（aarch64-linux-musl），
按 `windows-host/build.ps1` 里的参数列表调用即可（`-O2 -fPIE -static -pthread -include targets/<target>/target.h`）。

### 2. 推到手机并运行

```bash
adb push out/ghostlock-808sh /data/local/tmp/glA
adb shell chmod 755 /data/local/tmp/glA
adb shell 'cd /data/local/tmp && ./glA 2>&1'
```

### 3. 运行期旋钮（不需要重新编译）

| 变量 | 作用 |
|---|---|
| `SKIP_CHAIN=1` | 不触发 consumer，链完全不执行 → **稳定性基线**（已验证 3/3 干净通过） |
| `GL_DELTA=<n>` | 覆盖 `SKB_DATA_DELTA`（默认 `-0xe80`） |
| `GL_OWNER0=1` | `fake_lock->owner = 0`，让链在 `[9]` 早退 |
| `GL_W0PRIO=<n>` | 覆盖 fake waiter 的 prio（默认 130） |
| `GL_LOCKBAD=1` | 把 `fake_lock` 换成 `0xdead…`，用作"链是否真的走到 `[5]`"的**时延判据** |
| `SW_SPIN=1` | B 树必带：park 用用户态空转，不用 `nanosleep` |

判据约定（重要，见硬结论 3）：**<2 s 立刻 panic = 走到了；~25 s 看门狗重启 = 没走到。**

---

## 下一步

按 [03-pselect-cannot-reach-waiter](docs/03-pselect-cannot-reach-waiter.md) 的结论：

> **用 B 树的 `sendmsg` 载体做栈写，A 树的页内 `fake_lock` / `fake_task` / `fake_fops` + `rb_erase` 写原语保留。**

具体：把 `do_pselect_fake_lock_route()` 换成 `do_sendmsg_fake_lock_route()`，
用 cmsg 把 `init_task / fake_lock / 3` 打到 `T-0x2a0 / T-0x298 / T-0x290`，
后面 `punch_consume_go` → consumer `sched_setattr` → 链 → `rb_erase` 写
`ashmem_misc.fops` 全不动。

再往后按 L1 → L2 → L3 → `getenforce` → cred → KernelSU 推进。

---

## 出处与许可

- 利用思路与绝大部分代码来自 **[hsh114514/Kagerou](https://github.com/hsh114514/Kagerou)**（GPL-3.0）。
  本仓库是它的 **SH-04L 移植分支 + 调试记录**，不是从头实现。
- 本仓库同样以 **GPL-3.0** 发布，见 [LICENSE](LICENSE)。
- 设备符号表、`Image`/`vmlinux`、厂商 config 等大文件**未入库**（`808sh_kallsyms.txt` 5.6 MB、
  `vmlinux` 289 MB 等），按 `docs/04-kernel-build-notes.md` 与 `linux-vm/README.md` 可自行复现。
- SSH 私钥、ADB serial 等**不入库**（见 `.gitignore`）。

## 免责声明

仅供**自己拥有的设备**上的安全研究与教学。修改内核 / 提权会破坏设备的完整性保护，
可能导致变砖、丢数据、失去保修。请自行承担风险，不要用于他人设备。
