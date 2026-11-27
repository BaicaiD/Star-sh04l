# SH-04L 临时 root 进度总结（截至 2026-11-27 21:28）

设备：AQUOS R3 SH-04L，SM8150/Kars，`4.14.190-perf #5`，Android 11，SELinux **Enforcing**。

---

## 一、一句话总览

> **载体已经打通，且被实测证明能精确写中 `waiter->lock`。**
> **L1/L2/L3 三个档位在真机上仍然全部失败**——不是写不进去，而是链在拿到我们伪造的锁之后，
> 迟迟不能干净返回。当前正卡在"哪条路径拿了锁没还"的定位上。

```
[基础]  内核可编、符号表拿到、结构体偏移确认      ████████████ 100%
[载体]  payload 写进内核栈并验证 x24==fl          ████████████ 100%
[测量]  perf 预装采样 + 调用链 + 寄存器快照        ████████████ 100%
[L1]    真机通过（sched ret=0）                   ░░░░░░░░░░░░   0%
[L2]    真机通过                                   ░░░░░░░░░░░░   0%
[L3]    真机写原语生效                             ░░░░░░░░░░░░   0%
[后段]  cred 提权 / SELinux → Permissive / KSU     ░░░░░░░░░░░░   0%
```

---

## 二、已验证的硬事实（每条都有证据，可直接引用）

### 2.1 目标内核的 PI/futex 代码 = 原版 4.14.190

```
kernel/locking/rtmutex.c          diff = 0
kernel/locking/rtmutex_common.h   diff = 0
include/linux/rtmutex.h           diff = 0
kernel/futex.c                    diff = 0
__sched_setscheduler 239 行、rt_mutex_setprio 117 行 完全一致
```
→ QEMU 的结论可 1:1 搬到真机，不存在"厂商改了走法"。

### 2.2 内核可从 Sharp OSS 源码编出

`SH-04L_030000.tar.gz` → `kernel/msm-4.14` → `kars_defconfig`。
产物在 `build-out/`：`Image.gz`、`vmlinux`（289 MB，带 DWARF）、`System.map`。
6 处必要改动记在 `kbuild-notes.md`。

### 2.3 结构体偏移（DWARF + 设备 perf 双向确认）

```
rt_mutex_waiter (0x50): tree 0x00 / pi_tree 0x18 / task 0x30 / lock 0x38 / prio 0x40 / deadline 0x48
rt_mutex       (0x20): wait_lock 0x00 / rb_root 0x08 / rb_leftmost 0x10 / owner 0x18
task_struct    (0xf00): mm 0x5a0 / cred 0x800 / comm 0x808 / pi_lock 0x8c4 / pi_blocked_on 0x8e8
```

### 2.4 设备符号表

`boot_b_4.bin` → vmlinux-to-elf → **125,751 个符号**，基址 `0xffffff8008080000`。
（`/proc/kallsyms` 对 shell 返回全 0，这是唯一途径。）

### 2.5 真机栈几何（设备二进制反汇编实测）

```
el0_svc 入口帧 = 0x140（异常向量里全是 sub sp,sp,#0x140）
sendmsg : SyS_sendmsg 0x90 → ___sys_sendmsg 0x190（直接调用）
          ctl      = sp+0x10  → T-0x350   ← 已用反汇编核对
          iovstack = sp+0x38  → T-0x328
          address  = sp+0xb8  → T-0x2a8
pselect6: stack_fds = T-0x190   ← 勘误：早期写的 T-0x350 是错的，详见 03-pselect-cannot-reach-waiter.md
ppoll   : stack_pps = T-0x570
```

### 2.6 waiter 位置（perf 寄存器实测，多次复现）

```
waiter        = T-0x2d0   (x25 = task->pi_blocked_on)
waiter->lock  = T-0x298
waiter->task  = T-0x2a0
```

### 2.7 ⭐ 载体已打通（最关键成果）

实测 `x24 = x3 = fl`，且 `fl` 精确等于我们设置的值：

| 运行 | `fl` | 链实际用的 `x24` |
|---|---|---|
| `SW_LOCK_NAME` | `T-0x280` | `T-0x280` ✓ |
| 默认 | `T-0x350` | `T-0x350` ✓ |
| `SW_LOCK_IOV` | `T-0x328` | `T-0x328` ✓ |

**`name[0x10]` 精确落在 `waiter->lock` 上。** 之前"载体够不着"的所有结论都是错的。

打通它需要同时满足：

1. `sendmsg` 协议层 EINVAL 不影响 payload——地址拷贝在协议层**之前**执行
2. **载体之后不能有任何系统调用**：`pr_info`(write)、`nanosleep` 的栈帧会覆盖 `T-0x298`
3. 因此 park 必须是**用户态空转**（`SW_SPIN=1`）

### 2.8 死循环机制（QEMU A/B + 真机调用链）

真机调用链（`PERF_SAMPLE_CALLCHAIN`）：

```
#1 _raw_spin_unlock_irq+0x1c
#2 rt_mutex_adjust_prio_chain+0x1d8   ← B 路径（第二次 trylock 失败）
#3 rt_mutex_adjust_pi+0x9c
```

反汇编对照：

```
0xbac8: mov x0, x24
0xbacc: bl _raw_spin_trylock
0xbad0: cbz w0, 0xba60        → B 路径入口
0xba60: bl _raw_spin_unlock_irq  (返回到 +0x1d8)
```

---

## 三、L1 / L2 / L3 进度

### 三档在代码里实际写什么

```c
put64(lock, 0x00, 0);                 /* wait_lock = 0（未锁） */
if (level >= 2) { rb_root = w0; rb_leftmost = w0; }
if (level >= 3) { owner   = init_task | 1; }
```

| 级别 | 假锁内容 | 源码预期 | QEMU | 真机 |
|---|---|---|---|---|
| **L1** | 全零 | trylock 成功 → `!owner` → `return 0` | ✅ 走到 600 行返回 0 | ❌ 自旋，`fire_stop=0` |
| **L2** | + rb_root/leftmost=w0 | 同 L1 | ✅ 同上 | ❌ 自旋 |
| **L3** | + owner=init_task\|1 | 越过早退 → requeue → `rb_erase` 写原语 | ✅ 走到 `rt_mutex_dequeue_pi` | ❌ 自旋，`getenforce` 仍 Enforcing |

**三档真机表现完全一致**——都停在 `chain+0x1d8`。

---

## 四、当前卡点与已排除的可能

### 卡点

链拿到我们的假锁后，**第二次 trylock 必然失败**，进入无限 retry。

### 已用实验排除的可能

| 假设 | 实验 | 结论 |
|---|---|---|
| `ctl` 偏移算错 | 反汇编 `add x23, sp, #0x10` | ❌ 排除，偏移正确 |
| `sendmsg` 失败导致 ctl 没写入 | `SW_IOVLEN=0` 让 `import_iovec` 必成功 | ❌ 排除，行为不变 |
| `wait_lock` 初值决定结果 | `SW_LOCK_LOCKED=1`（显式上锁） | ❌ 排除，与全零一致 |
| 假锁内容被栈活动覆盖 | 搬进 `name[]`（`SW_LOCK_NAME`） | ❌ 排除，`fl` 确认生效 |
| 采样样本被别的调用点污染 | 加 `PERF_SAMPLE_CALLCHAIN` | 部分排除，仍混桶 |

### 当前最可能的原因

> **链在第一次 trylock 成功后就一直持有锁，从未释放**，所以第二次 trylock 必失败。
> 票锁语义下：`trylock` 成功会把 `next += 0x10000`，只有配对的 unlock 才能还原。
> 初始值是 0 还是 0x10000，自然毫无区别——这与所有实测**完全吻合**。

---

## 五、已修复的工具/流程缺陷（都是真实踩过的坑）

| # | 缺陷 | 现象 | 修法 |
|---|---|---|---|
| 1 | park 用 `nanosleep` | payload 被系统调用帧冲掉 | 改回用户态空转（`SW_SPIN=1` 必须带） |
| 2 | 载体后打日志 | `write()` 帧覆盖 `T-0x298` | 结果存全局变量，由主线程打印 |
| 3 | stdout 块缓冲 | panic 时日志全丢，只能看到 0 字节 | `setvbuf(_IONBF)` |
| 4 | consumer tid 晚写 | `tid=0`，perf 绑到主线程，整轮作废 | tid 作为线程第一件事上报 |
| 5 | consumer 线程打日志 | 卡在 stdio 的 FILE 锁，`calls=0` | consumer 线程**完全不做 I/O** |
| 6 | 采样器 `(ip,sp)` 分桶 | 链体多个 unlock 调用点混在一起 | 改按 `cc[2]`（调用者返回地址）分桶 |
| 7 | 一次 PowerShell 正则改文件 | UTF-8 被按 GBK 读写，注释全毁 | 已修回（非 ASCII 剥离），**后续只用 edit 工具** |

---

## 六、下一步（按你定的策略：B 已完成，现在做打点定位）

### 已完成：B（变量隔离）

`SW_LOCK_NAME=1` 把假锁整体放进 `name[]`（`address[]`，唯一被证明能落地的写入）：

```
fl = T-0x280
  name[0x28] → wait_lock
  name[0x30] → rb_root
  name[0x38] → rb_leftmost
  name[0x40] → owner
```
与 waiter 自身字段零重叠。实测 `fl = name+0x28` ✓。

### 进行中：打点定位漏 unlock 的分支

采样器已改为按**调用者返回地址**分桶，A/B 两处调用点会分开计数：

```
caller = text+0xbba48   ← A：第一次 trylock 失败
caller = text+0xbba68   ← B：第二次 trylock 失败
```

**两个结果对应完全不同的修补方向：**

| 观测 | 含义 | 下一步 |
|---|---|---|
| **只有 B 桶** | 第一次 trylock 永远成功，链在 body 里二次取锁 → 锁被持有未还 | 找"拿锁后没还"的那条路径，对照 `rtmutex.c` |
| **A 桶出现** | 上锁生效，第一次就失败 | 说明 `wait_lock` 仍非零，回头查 ctl 落地 |

### 待办（按顺序）

1. 读出 A/B 两桶计数 → 定位具体分支
2. 针对该分支让链走"早退返回"路径（方案 A，**你已要求暂缓，不合并**）
3. L1 打通 → L2 → L3
4. L3 生效 → `getenforce` 变 Permissive → cred 提权 → KernelSU

---

## 七、操作备忘

```bash
adb push port808sh/out/ghostlockB-sh04l /data/local/tmp/glB
adb shell chmod 755 /data/local/tmp/glB

# 标准测试命令（SW_SPIN 必须带）
SW_TEST=selinux SW_LEVEL=1 SW_SPIN=1 SW_LOCK_NAME=1 SW_LOCK_LOCKED=1 \
  ./glB > log.txt 2>&1 </dev/null &
```

坑：
- 失败后设备常掉一个核 → `adb` 读文件超时 → **长按电源键 12–15 秒重启**
- 读大文件用 `dd if=... bs=512 skip=N count=1` 分段读，比 `cat` 稳
- `adb daemon not running` 提示会混进输出，注意过滤

---

## 八、关键文件

| 文件 | 内容 |
|---|---|
| `ghostlock-sh04l-buildB/src/stackwrite.c` | 载体 + 采样器 + L1/L2/L3 逻辑（唯一改动点） |
| `port808sh/buildB.ps1` | B 树编译脚本 |
| `progress-summary.md` | 本文档 |
| `kbuild-notes.md` | 内核编译记录（6 处改动） |
| `qemu-lab/FINDINGS.md` | QEMU 实验记录 |
| `ghostlock-sh04l-buildB/src/stackwrite.c.damaged` | 编码损坏前的副本（可删） |
