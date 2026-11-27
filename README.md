<div align="center">

# 🤖 kagerou-sh04l-port

**把 CVE-2026-43499（futex PI `rt_mutex_waiter` UAF）移植到 AQUOS R3 的研究仓**

从 [Kagerou](https://github.com/hsh114514/Kagerou) 移植 · 目标：临时 root → Permissive → KernelSU

<br/>

![device](https://img.shields.io/badge/device-AQUOS%20R3%20SH--04L-1A73E8?logo=android&logoColor=white)
![soc](https://img.shields.io/badge/SoC-SM8150%20%C2%B7%20Kars-4285F4)
![android](https://img.shields.io/badge/Android-11-3DDC84?logo=android&logoColor=white)
![kernel](https://img.shields.io/badge/kernel-4.14.190--perf-0F9D58?logo=linux&logoColor=white)

![arch](https://img.shields.io/badge/arch-arm64-607D8B)
![selinux](https://img.shields.io/badge/SELinux-Enforcing-EA4335)
![cve](https://img.shields.io/badge/CVE--2026--43499-F57C00)
![license](https://img.shields.io/badge/license-GPL--3.0-blue)

<br/>

![status](https://img.shields.io/badge/status-research%20in%20progress-FBBC04)
![exploit](https://img.shields.io/badge/exploit-primitive%20not%20yet%20fired-EA4335)

</div>

---

> [!WARNING]
> **当前状态：未打通。**
> 写原语的**前半段**（`sendmsg` 载体精确覆盖栈上 `waiter->lock`）已验证可用；
> PI 链在真机上**活锁**，`rb_erase` 写原语尚未触发，更后面的 cred / Permissive / KernelSU 都还没开始。

---

## 🎯 一句话看板

| | |
|:--|:--|
| 🧩 **目标** | 临时 root → SELinux `Permissive` → 加载 KernelSU LKM |
| 🧨 **入口** | `sched_setattr` → `__sched_setscheduler` → `rt_mutex_adjust_pi` → `rt_mutex_adjust_prio_chain` |
| 🏁 **写原语** | `rb_erase` 把 `fake_fops` 写进 `ashmem_misc.fops` |
| 🚧 **卡点** | 链拿到假锁后进 `goto retry` 活锁 → 约 25–35 s 后看门狗重启 |
| 🔑 **最新结论** | `pselect` 载体**结构性够不到** waiter，必须换 `sendmsg` |

---

## 📈 进度总览

总体：`▰▰▰▰▰▰▰▰▰▰▱▱▱▱▱▱▱▱▱▱` **5 / 9 模块完成** · 基础设施全部就绪，利用链未打通

| 模块 | 状态 | 进度 | 关键数据 |
|:--|:--:|:--:|:--|
| 内核源码编译 | ✅ 完成 | `▰▰▰▰▰▰▰▰▰▰` | Sharp OSS → `kars_defconfig` → `Image.gz` |
| 设备符号表恢复 | ✅ 完成 | `▰▰▰▰▰▰▰▰▰▰` | **125,751** 符号 @ `0xffffff8008080000` |
| 结构体偏移 | ✅ 完成 | `▰▰▰▰▰▰▰▰▰▰` | DWARF + 真机 perf 双向确认 |
| 内核栈几何 | ✅ 完成 | `▰▰▰▰▰▰▰▰▰▰` | 8 个 syscall 的缓冲区落点 |
| `sendmsg` 载体 | ✅ 完成 | `▰▰▰▰▰▰▰▰▰▰` | `x24 == fl`，三种落点全中 |
| `pselect` 载体 | ❌ 否决 | `▱▱▱▱▱▱▱▱▱▱` | 差 `0x160`，结构性不可达 |
| PI 链干净返回（L1） | 🟡 卡住 | `▰▰▱▱▱▱▱▱▱▱` | 活锁 → 看门狗重启 |
| `rb_erase` 写原语（L3） | ⬜ 未开始 | `▱▱▱▱▱▱▱▱▱▱` | 依赖上一步 |
| cred / Permissive / KSU | ⬜ 未开始 | `▱▱▱▱▱▱▱▱▱▱` | 依赖写原语 |

<details>
<summary><b>🗂 每个模块的原始证据</b></summary>

<br/>

| 模块 | 证据 |
|:--|:--|
| 内核编译 | `Image.gz` / `vmlinux` / `System.map`，见 [04-kernel-build-notes](docs/04-kernel-build-notes.md) |
| 符号表 | `boot_b_4.bin`（96 MB boot v2）→ kernel 41.8 MB → `vmlinux-to-elf` |
| PI 代码一致性 | `rtmutex.c` / `rtmutex_common.h` / `include/linux/rtmutex.h` / `futex.c` 与上游 `diff = 0` |
| 结构体 | `task_struct` `0xf00`、`rt_mutex` `0x20`、`rt_mutex_waiter` `0x50` |
| 栈几何 | 设备内核 `sys_futex` / `do_futex` / `sys_pselect6` / `core_sys_select` 反汇编 |
| `sendmsg` 载体 | `SW_LOCK_NAME` / 默认 / `SW_LOCK_IOV` 三组 `fl == x24` |
| 活锁 | 三次独立运行，日志停在 `before sched_setattr`，重启延迟一致 |

</details>

---

## 🧠 利用链长什么样

```mermaid
flowchart LR
    A["sched_setattr"] --> B["__sched_setscheduler<br/>core.c:4443"]
    B --> C["rt_mutex_adjust_pi<br/>rtmutex.c:1126"]
    C --> D["rt_mutex_adjust_prio_chain<br/>rtmutex.c:448"]
    D --> E{"[5] raw_spin_trylock<br/>fake_lock → wait_lock"}
    E -->|失败| R["goto retry<br/>活锁 → 看门狗"]
    E -->|成功| F["[7] dequeue / enqueue"]
    F --> G["[11] rt_mutex_dequeue_pi"]
    G --> H["rb_erase_cached<br/>→ rb_set_parent"]
    H --> I["写入 ashmem_misc_fops<br/>= fake_fops"]
    I --> J["open /dev/ashmem<br/>走假 fops"]

    style A fill:#1A73E8,color:#fff
    style R fill:#EA4335,color:#fff
    style I fill:#3DDC84,color:#000
    style J fill:#0F9D58,color:#fff
```

<details>
<summary><b>🔍 链内每一步的行号对照（<code>rtmutex.c</code>）</b></summary>

<br/>

| 步 | 行 | 行为 | 我们的值 |
|:--|--:|:--|:--|
| `[3]` | 518 | `!waiter` 则退出 | waiter 非空 |
| — | 537 | `next_lock != waiter->lock` 则退出 | 相等（`fake_lock`） |
| — | 569 | `rt_mutex_waiter_equal(waiter, task_to_waiter(task))` | prio 不同 → 继续 |
| `[5]` | 585 | `raw_spin_trylock(&lock->wait_lock)` | `wait_lock = 0` → 成功 |
| `[6]` | 600 | `lock == orig_lock \|\| rt_mutex_owner(lock) == top_task` | 都不是 |
| — | 661 | `prerequeue_top_waiter = rt_mutex_top_waiter(lock)` | `fake_w0` |
| `[7]` | 664 / 685 | `rt_mutex_dequeue` / `rt_mutex_enqueue` | — |
| `[9]` | 698 | `!rt_mutex_owner(lock)` → 直接 `return 0` | owner 非 0 才继续 |
| `[10]` | 711 | `task = rt_mutex_owner(lock)` | `fake_task` |
| `[11]` | 716 | `rt_mutex_dequeue_pi(task, prerequeue_top_waiter)` | ★ **写原语在这里** |
| `[12]` | 759 | `next_lock = task_blocked_on_lock(task)` | `fake_task->pi_blocked_on = 0` → 退出 |

**写原语那一步**：`rt_mutex_dequeue_pi(fake_task, fake_w0)` → `rb_erase_cached(&fake_w0->pi_tree, …)`
→ `rb_set_parent(child = write_right, parent = write_pc)`，把 `write_pc`（= `fake_fops`）
写进 `*(write_right)`（= `ashmem_misc_fops`）。

</details>

---

## 💡 三条必须先知道的硬结论

> [!IMPORTANT]
> ### ① 厂商没有改 PI 代码
> `kernel/locking/rtmutex.c`、`rtmutex_common.h`、`include/linux/rtmutex.h`、`kernel/futex.c`
> 与上游 v4.14.190 **逐字节相同**；`__sched_setscheduler`（239 行）、`rt_mutex_setprio`（117 行）也完全一致。
>
> ➡️ 在别的 4.14.190 上得到的链行为可以 **1:1** 搬过来。

> [!CAUTION]
> ### ② `pselect` 载体够不到 waiter —— A 树路线不可行
> 本仓库最新、也最关键的结论，**推翻了早期文档里的 `pselect6: stack_fds = T-0x350`**：
>
> ```text
> sys_pselect6        帧 0xa0  ──直接 bl──>  core_sys_select  帧 0x1c0
> core_sys_select:    add x21, sp, #0x50        → stack_fds = sp+0x50
>
> sp(core_sys_select) = T-0x1e0      (T = el0_svc 之前的 sp = 栈顶)
> stack_fds           = T-0x190
> fds.ex  落在        = T-0x140      ← init_task / fake_lock / prio 写在这里
> pselect 能写的最低   = T-0x1d8
>
> 而 futex waiter 在  T-0x2d0，waiter->task = T-0x2a0   ← 需要写到这里
> 偏差 0x160，且 waiter 比 core_sys_select 整个帧更深
> ```
>
> waiter 在 `core_sys_select` 的**帧之下**，调 `n` 只会让 in/out/ex 往高地址走，
> 永远写不到。完整推导 → [03-pselect-cannot-reach-waiter](docs/03-pselect-cannot-reach-waiter.md)
>
> **实验反证**：把 `waiter->lock` 换成非规范地址 `0xdead000000000000`，
> 如果链走到了 `[5]` 应该是**立刻**页错误；实测仍是 ~25 s 看门狗 —— 说明**链从未解引用我们布置的锁**。

> [!WARNING]
> ### ③ 真机上的失败是**活锁**，不是内存破坏
> 不是 oops，而是链卡住 → 软锁死检测器约 20 s 后 panic → 重启。
>
> | 观测到的重启延迟 | 含义 |
> |:--|:--|
> | `< 2 s` 立刻 panic | 内核真的解引用了我们布置的指针 → **链走到了** |
> | `~25–35 s` 看门狗 | 自旋 / 活锁 → **没走到**，或卡在别处 |
>
> 早期 A/B 采样「第一次 trylock 永远成功、第二次永远失败」指向同一方向：
> 票锁第一次 trylock 把 `next += 0x10000` 之后，没有配对的 unlock 把 `owner` 也推进，
> 第二次 trylock 必然失败并回到 retry 循环。

---

## 🌳 A 树 vs B 树

| | **A 树** `exploit/a-tree/` | **B 树** `exploit/b-tree/` |
|:--|:--|:--|
| 载体 | `pselect` 的 `stack_fds` | `sendmsg` 的 `address[]` / `ctl` |
| 假锁位置 | **页内**（KernelSnitch order-3 页） | **栈内**（`name[]` = `address[]`） |
| 写栈 waiter | 靠 fd_set 覆盖 | 靠 cmsg 覆盖 |
| 裁决 | ❌ **结构性不可用** | ✅ 载体已验证 `x24 == fl` |
| 额外件 | `fops.c` 的 24 次重试路由 | `stackwrite.c` 的 L1/L2/L3 + perf 采样 |
| 用途 | 上游 Kagerou 的真实路线 | 为做变量隔离拆出的最小分支 |

### 载体候选：谁能碰到 `waiter->task`（`T-0x2a0`）

| syscall | 帧链 | 缓冲区落点 | 覆盖 `T-0x2a0` |
|:--|:--|:--:|:--:|
| `futex` WAIT_REQUEUE_PI | `0x70` → `0x1f0` | waiter `T-0x2d0` | — 目标本身 |
| `sendmsg` | `0x90` → `0x190` | `ctl` `T-0x350` · `address` `T-0x2a8` | ✅ **覆盖** |
| `pselect6` | `0xa0` → `0x1c0` | `stack_fds` `T-0x190` | ❌ 差 `0x160` |
| `ppoll` | `0x90` → `0x400` | `stack_pps` `T-0x570` | ⚠️ 够深，未验证可利用性 |

---

## 📁 仓库结构

<details open>
<summary><b>展开 / 收起</b></summary>

<br/>

```text
kagerou-sh04l-port/
├── README.md                  ← 本文件
├── LICENSE                    ← GPL-3.0（继承自 Kagerou）
├── docs/                      ← 文档：已验证数据、推导、勘误
│   ├── 01-verified-data.md            ★ 已验证数据总表（唯一权威来源）
│   ├── 02-progress-summary.md         ← 进度总结（含 L1/L2/L3 定义）
│   ├── 03-pselect-cannot-reach-waiter.md  ★ pselect 不可用的推导
│   ├── 04-kernel-build-notes.md       ← 内核编译的 6 处改动
│   ├── 05-kagerou-analysis.md         ← 上游 Kagerou 实现分析
│   ├── 06-kagerou-implementation.md   ← 上游实现细节（长文）
│   ├── 07-offsets.md                  ← 设备符号偏移
│   └── 08-task_struct_offsets.h       ← 偏移头文件
├── linux-vm/                  ← 在 Linux 构建机上做的全部操作
│   ├── README.md                      ★ 操作日志（13 个阶段）
│   ├── TASKS.md                       ← 127 个脚本的逐条索引
│   ├── tasks/                         ← 全部 bash 脚本（127 个）
│   └── qemu-lab/                      ← QEMU 实验环境（脚本 / gdb / 探针）
├── windows-host/              ← Windows 侧的编排
│   ├── README.md
│   ├── remote.ps1 / ssh-remote.ps1    ← 本地脚本 base64 后喂给远端 bash
│   ├── build.ps1 / buildB.ps1         ← zig 交叉编译 exploit（A 树 / B 树）
│   └── push.ps1                       ← 一键上传到 GitHub
├── device/                    ← 在手机上执行的脚本
│   ├── README.md
│   └── device_probe.sh · poll.sh · threads.sh
└── exploit/
    ├── README.md
    ├── build.sh               ← Linux 侧交叉编译入口（zig / musl-gcc）
    ├── a-tree/                ← A 树：pselect 载体 + 页内 fake_lock/waiter/fops
    ├── b-tree/                ← B 树：sendmsg 载体 + 栈内假锁（变量隔离实验）
    └── tools/                 ← 偏移 / 符号辅助脚本
```

</details>

---

## 🚀 快速开始

### ⓪ 一键上传到 GitHub

仓库已 `git init` 并提交好（`main` 分支，3 个 commit），只需补一个 remote：

```powershell
cd windows-host
powershell -NoProfile -ExecutionPolicy Bypass -File .\push.ps1 `
  -Remote https://github.com/<你的账号>/kagerou-sh04l-port.git
```

<details>
<summary>或者手动两条命令</summary>

```bash
git remote add origin https://github.com/<你的账号>/kagerou-sh04l-port.git
git push -u origin main
```

</details>

> [!NOTE]
> 入库体积约 **1.2 MB / 315 个文件**。`vmlinux`、`Image`、`808sh_kallsyms.txt`
> 等大文件，以及 `.dsh-ssh/` 私钥都已被 `.gitignore` 排除。

### ① 编译 exploit

**🪟 Windows（zig）**

```powershell
cd windows-host
powershell -File .\build.ps1 -Tree a-tree -Target 808sh
# → out/ghostlock-808sh
```

**🐧 Linux**

```bash
cd exploit
./build.sh                  # A 树
TREE=b-tree ./build.sh      # B 树
```

产物是 `aarch64-linux-musl` **静态 ELF**，`adb push` 即可运行，不依赖 bionic。

### ② 推到手机并运行

```bash
adb push out/ghostlock-808sh /data/local/tmp/glA
adb shell chmod 755 /data/local/tmp/glA
adb shell 'cd /data/local/tmp && ./glA 2>&1'
```

### ③ 运行期旋钮（不用重新编译）

| 旋钮 | 作用 | 实测 |
|:--|:--|:--:|
| `SKIP_CHAIN=1` | 不触发 consumer，链完全不执行 → **稳定性基线** | ✅ 3/3 干净通过 |
| `GL_DELTA=<n>` | 覆盖 `SKB_DATA_DELTA`（默认 `-0xe80`） | ⚪ 两值同表现 |
| `GL_OWNER0=1` | `fake_lock->owner = 0`，让链在 `[9]` 早退 | ❌ 无效 |
| `GL_W0PRIO=<n>` | 覆盖 fake waiter 的 `prio`（默认 `130`） | ⚪ 未单测 |
| `GL_LOCKBAD=1` | `fake_lock` 换成 `0xdead…`，充当**时延判据** | ❌ 无立刻 panic |
| `GLIDE_LOCK_BUSY=1` | `fake_lock->wait_lock = 1`，强制 `[5]` 失败 | ❌ 无效 |
| `SW_SPIN=1` | B 树必带：park 用用户态空转，不用 `nanosleep` | ✅ 必须 |

> [!TIP]
> **判据约定**：`<2 s` 立刻 panic = 走到了；`~25 s` 看门狗重启 = 没走到。

---

## ⏭️ 下一步

> [!IMPORTANT]
> **用 B 树的 `sendmsg` 载体做栈写，A 树的页内 `fake_lock` / `fake_task` / `fake_fops` + `rb_erase` 写原语保留。**

| # | 动作 | 状态 |
|:--:|:--|:--:|
| 1 | `do_pselect_fake_lock_route()` → `do_sendmsg_fake_lock_route()` | ⬜ |
| 2 | 用 cmsg 把 `init_task / fake_lock / 3` 打到 `T-0x2a0 / T-0x298 / T-0x290` | ⬜ |
| 3 | `punch_consume_go` → `sched_setattr` → 链 → `rb_erase` 全不动 | ⬜ |
| 4 | L1 打通（`sched ret=0` 且不卡死） | ⬜ |
| 5 | L2 / L3 → `getenforce` 变 `Permissive` | ⬜ |
| 6 | cred 提权 → 加载 KernelSU LKM | ⬜ |

---

## 📜 出处与许可

| | |
|:--|:--|
| 📦 **上游** | [hsh114514/Kagerou](https://github.com/hsh114514/Kagerou)（GPL-3.0）—— 利用思路与绝大部分代码 |
| 🧬 **本仓库** | 它的 **SH-04L 移植分支 + 调试记录**，不是从头实现 |
| ⚖️ **许可** | **GPL-3.0**，见 [LICENSE](LICENSE) |
| 🚫 **未入库** | `808sh_kallsyms.txt`(5.6 MB)、`vmlinux`(289 MB)、`Image`、厂商 config、SSH 私钥、ADB serial |
| 🔁 **如何复现** | [docs/04-kernel-build-notes.md](docs/04-kernel-build-notes.md) + [linux-vm/README.md](linux-vm/README.md) |

> [!CAUTION]
> **免责声明**：仅供**自己拥有的设备**上的安全研究与教学。修改内核 / 提权会破坏设备的完整性保护，
> 可能导致变砖、丢数据、失去保修。请自行承担风险，不要用于他人设备。

<div align="center">
<br/>
<sub>Made with 🧪 for SH-04L · GPL-3.0 · 数据以 <code>docs/01-verified-data.md</code> 为准</sub>
</div>
