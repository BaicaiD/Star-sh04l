# QEMU 实验记录（SH-04L PI 链调试）

环境：Ubuntu 22.04 VM（无 KVM，TCG），vanilla `linux-4.14.190`，
`aarch64-linux-gnu-gcc 11.4.0`，QEMU 6.2，`gdb-multiarch` 12.1。

> 为什么 vanilla 能代表设备：SH-04L 的 `kernel/locking/rtmutex.c`、`rtmutex_common.h`、
> `include/linux/rtmutex.h`、`kernel/futex.c` 与上游 4.14.190 **逐字节相同**，
> `__sched_setscheduler`（239 行）和 `rt_mutex_setprio`（117 行）也完全一致。见 `kbuild-notes.md`。

---

## 实验 1：真实 PI 竞争下命中链

`pi_demo` 里线程 A 取 `FUTEX_LOCK_PI`，线程 B 阻塞其上，main 对 B 调
`sched_setattr(SCHED_FIFO,50)`。

在 `rt_mutex_adjust_prio_chain` 断下来的栈：

```
#0 rt_mutex_adjust_prio_chain (task=..., chwalk=MIN_CHAINWALK, orig_lock=0,
                               next_lock=0xffffffc03d25e110, orig_waiter=0, top_task=task)
#1 rt_mutex_adjust_pi
#2 __sched_setscheduler
#3 sched_setattr
#4 SYSC_sched_setattr
```

活的 waiter / lock：

```
waiter @ 0xffffff800a79bc70  tree_entry={pc=1,r=0,l=0}  task=...  lock=...  prio=120
lock   @ 0xffffffc03d25e110  wait_lock={owner=2,next=2}  leftmost=waiter  owner=0x...8001
```

关键：arm64 4.14 用的是 **ticket spinlock**（`{u16 owner; u16 next;}`），
`owner == next` 即**未锁定**。进入链时它是 `{2,2}`，可以 trylock 成功。

## 实验 2：A/B 证伪/证实

在链入口把真锁的 `wait_lock` 改成锁定态，再让它跑：

| 组 | 写入值 | 含义 | 结果 |
|---|---|---|---|
| 对照 | 不动 `{2,2}` | 未锁 | `sched_setattr -> 0`，链正常完成，锁正常交接 |
| 测试 | `0x00010000` = `{owner=0,next=1}` | 已锁 | 连续多次命中 `retry:`（行 502），程序永不返回 |

测试组两次命中的栈均为：

```
#0 rt_mutex_adjust_prio_chain at rtmutex.c:502   (retry:)
#1 rt_mutex_adjust_pi         at rtmutex.c:1145
```

## 结论

`rtmutex.c` 里唯一能把链卡死的紧凑循环是：

```c
	if (!raw_spin_trylock(&lock->wait_lock)) {
		raw_spin_unlock_irq(&task->pi_lock);
		cpu_relax();
		goto retry;          /* 行 581 -> 498 */
	}
```

只要 `wait_lock` 的 `owner != next` 且没有别人会释放它，就是**永久自旋**：
中断仍开着，但抢占计数不为零，调度器进不去 → 软锁死 + RCU stall。

这与 SH-04L 真机症状（`sched_setattr` 不返回、CPU 转圈、`adb` 之后变卡）完全吻合。

## 实验 3：栈深测量 + 零化假锁验证

`st_probe` 反复调用 `sched_setattr(self)`，gdb 在 `SyS_sched_setattr` 断下后，
把栈上 `[sp0-0x2000, sp0)` 全部填 `0xAA`，再在深处放一个全 0 的假 waiter/lock，
把 `task->pi_blocked_on` 指过去，然后放行。

（`current` 的取法：遍历 `init_task.tasks`，取 `stack` 范围包含 `$sp` 的那个 task。
gdb-multiarch 不暴露 `sp_el0`，`get_current()` 用不了。）

结果：

```
fake lock @ sp0-0x1e00        wait_lock = {owner=0, next=0}
命中 rtmutex.c:585            (if (!raw_spin_trylock(&lock->wait_lock)))
→ 没有回到 retry
命中 rtmutex.c:600            (if (lock == orig_lock || rt_mutex_owner(lock) == top_task))
trylock 处 sp = sp0 - 0x1a0
```

两点结论：

1. **零化的假锁能通过 trylock**，链继续往下走 —— 与实验 2 的锁定态形成干净对照。
2. **整条 sched 路径只占 0x1a0 栈**，比 `sendmsg` 帧（真机实测 0x360）浅得多。

推论：假锁只要在 `sendmsg` 里被写成了 0，`sched_setattr` 这条路径**碰不到它**
（0x1a0 < 0x2a8）。所以真机卡死更可能是 **假锁那 8 字节压根没被写成 0 / 写错地址**，
而不是"写了之后被覆盖"。

## 实验 4：假 waiter 被触发路径自己的栈帧覆盖（当前最重要的发现）

用 gdb 在任务栈上按真机几何摆好假 waiter / 假锁：

```
T  = stack + 0x4000
WB = T-0x2d0   (stale waiter)
fl = T-0x350   (fake rt_mutex)
w0 = T-0x280   (fake top waiter)
```

栽种后 `waiter->lock = T-0x350`；等链入口再读，它变成了 `T-0x240`（= `WB+0x90`）。

原因是栈深度算错了：

```
SyS_sched_setattr 入口 sp0 = T-0x140
链自身 sp                 = sp0-0x1a0 = T-0x2e0
假 waiter WB              = T-0x2d0     <-- 在 T-0x2e0 之上！
```

`T-0x2d0` 落在 `[T-0x2e0, T-0x140]` 这段**调度 syscall 自己的活动栈帧**里，
所以 `waiter->lock` 还没被链读到就被覆盖成了一个栈指针。

链随后执行：

```c
if (next_lock != waiter->lock)   /* next_lock 是栽种时的旧值，已经被改掉 */
        goto out_unlock_pi;
```

在 QEMU 里这次是"干净地提前退出"；在真机上，被覆盖出来的那个指针会被拿去
`raw_spin_trylock()`，而它的 `owner != next`，于是落入实验 2 证实的
`goto retry` 死循环 —— **这就是真机卡死的原因**。

安全区是**深于触发 syscall 自身 sp** 的地方，即 `< T-0x2e0`。

## 实验 5：跨任务触发 → 受害者栈不再被覆盖（解法验证）

`c_probe` 循环调用 `sched_setattr(1, ...)`，gdb 把假 waiter 栽在 **PID 1** 的栈上：

```
受害者 (PID 1) stack = 0xffffff8008048000
触发者 sp            = 0xffffff800a6ebec0      <- 不同的栈

chain entry:
  x0 (task) = 0xffffffc03d9c0000 == victim      ✓
  x3 next_lock  = 0xffffff800804bcb0
  waiter->lock  = 0xffffff800804bcb0  (栽种值)   SURVIVED = 1  ✓
  waiter->prio  = 1                   (栽种值)   ✓
  fake lock wait_lock = 0
```

对比实验 4（自触发，同一任务）：`waiter->lock` 被覆盖成 `WB+0x90`。
跨任务触发时**完好无损**。

结论：**PI 链跑在触发者的栈上，读的是受害者的栈；只要两者不是同一个任务，
假 waiter 就不会被触发路径踩到。**

（该次运行末尾出现 `Kernel panic - Attempted to kill init`，是因为我们劫持了 PID 1
的 PI 链并让它执行 requeue，属实验副作用，不影响结论。）

---

# 真机侧（SH-04L）

## 设备符号表的来之不易

`/proc/kallsyms` 对 shell 把地址全返回 0（`kptr_restrict`），但内核镜像里内嵌着
完整 kallsyms。从 stock boot 镜像还原：

```
boot_b_4.bin (96 MB)  --Android boot v2, page 4096-->
  kernel 41.8 MB @ 0x1000  (原始 arm64 Image, magic "ARMd", text_offset 0x80000)
  ramdisk 11.9 MB @ 0x27e2000
vmlinux-to-elf kernel.raw kernel.elf
  -> kallsyms_names @ 0x018fb500, 125751 symbols
  -> 猜出的基址 0xffffff8008080000（与 KIMAGE_TEXT_BASE 一致，自洽）
```

有了它才能把 perf 采到的 IP 变成函数名。

## 卡死点定位（决定性）

预热采样器（必须在触发**之前** `perf_event_open`，否则 IPI 送不到关中断的 CPU）：

```
samples=4095
ip=ffffff92122566fc  text+11d66fc  cnt=3123
   -> 设备符号表: _raw_spin_unlock_irq + 0x1c
```

`_raw_spin_unlock_irq` 在 `rtmutex.c` 里只被一个地方调用：

```c
	if (!raw_spin_trylock(&lock->wait_lock)) {
		raw_spin_unlock_irq(&task->pi_lock);
		cpu_relax();
		goto retry;
	}
```

样本为什么全部堆在这一个地址：这段循环**关中断**运行，唯一开中断的窗口就是
`local_irq_enable()` 那几条指令，软件定时器只能在那里触发采样。

**结论：consumer 确实卡在 `goto retry` 死循环。**

## 六点锁指针扫描：全部落空

把假锁指针 `fl` 同时铺到下列候选 waiter 基址的 `lock` 字段（`w+0x38`）：

```
w_off ∈ {0x2d0, 0x2c0, 0x2b0, 0x2a0, 0x290, 0x280}   (SW_PROBE_LOCK=1)
ctl 全零 => fl.wait_lock = 0, owner = 0
```

若任一命中，`waiter->lock = fl`，trylock 必成功、链在 `if (!rt_mutex_owner(lock))`
直接 `return 0`。实测仍然自旋：

```
ip=text+11d66fc  cnt=3123   (与未扫描时同一地址)
```

**结论：`task->pi_blocked_on` 指向的 waiter 不在这六个位置，
链 trylock 的是真实的 rt_mutex（被 owner 线程持有），所以必然失败。**

下一步：用 `PERF_SAMPLE_REGS_INTR` 在自旋点抓寄存器——`lock` 是跨调用存活的
局部量，必然躺在某个 callee-saved 寄存器里，读出来就知道链到底在用哪个地址。

---

---

# 真机栈几何（从设备二进制反汇编实测）

从 `kernel.elf`（boot_b_4.bin 还原）直接读函数序言，比 perf 深度直方图可靠得多。

## 帧链与缓冲区落点

```
el0_svc 入口                        T - 0x140
```

| 系统调用 | 帧链 | sp | 缓冲区 |
|---|---|---|---|
| `sendmsg` | SyS_sendmsg 0x90 → __sys_sendmsg 0x90 → ___sys_sendmsg 0x190 | T-0x3f0 | ctl `sp+0x10`=T-0x3e0；iovstack `sp+0x38`=T-0x3b8；address `sp+0xb8`=T-0x338 |
| `pselect6` | SyS_pselect6 0xa0 → core_sys_select 0x1c0 | T-0x3a0 | stack_fds `sp+0x50`=T-0x350（256 B） |
| `ppoll` | SyS_ppoll 0x90 → do_sys_poll 0x400 | T-0x5d0 | stack_pps `sp+0x60`=T-0x570 |
| `poll` | SyS_poll 0x60 → do_sys_poll 0x400 | T-0x5a0 | stack_pps = T-0x540 |
| `writev`/`readv` | SyS_writev 0x50 → vfs_writev 0xf0 | T-0x280 | iovstack `sp+0x30`=T-0x250 |

> 注意：`target.h` 里记的 `___sys_sendmsg` 深度 0x360 是错的，漏了 `__sys_sendmsg`
> 那一层 0x90。真实是 0x3f0，所以 `SW_ADDR_OFF/CTL_OFF/IOV_OFF` 全部偏 0x90。

## 目标：waiter 的字段

perf 寄存器实测（`rt_mutex_adjust_prio_chain` 入口 x25 = `task->pi_blocked_on`）：

```
waiter      = T - 0x2d0        （= T-0x2d0，和 futex 帧推导一致）
waiter->lock      = T - 0x298   （+0x38，反汇编 ldr x8,[x25,#56] 确认）
waiter->task      = T - 0x2a0
waiter->prio      = T - 0x290
waiter->deadline  = T - 0x288
```

## 为什么所有载体都失败

| 载体 | 覆盖 waiter？ | 受控数据能写到 lock 吗 |
|---|---|---|
| sendmsg | address `T-0x338..T-0x2b8`，waiter 顶端擦边 | ❌ waiter 的 lock 落在 `___sys_sendmsg` 保存 x24/x23 的槽位，被内核寄存器值覆盖（实测链读到 `kbase+0x1380000`） |
| pselect6 | stack_fds `T-0x350..T-0x250`，waiter 在 +0x80 ✅ | ❌ 6 段布局：用户可控只有前 `3*size ≤ 126` 字节，waiter 在 128，落在 `res_*` 清零区（lock 会变 NULL） |
| ppoll | `T-0x570` 以下 | ❌ 差太远 |
| writev | `T-0x250..T-0x1d0` | ❌ 在 waiter 之上，差 8 字节 |

**没有任何标准载体能把受控数据放到 `T-0x298`。** 这解释了 L1/L2/L3、SW_LOCK_ZERO、
SW_LOCK_IOV、六点扫描为何全部无效——不是参数错，是载体够不着。

## 出路

不一定要死磕 `futex_wait_requeue_pi` 的 waiter（`T-0x2d0`）。不同的 futex 操作把
waiter 放在**不同深度**（各自是 `futex_lock_pi` / `futex_wait_requeue_pi` 的局部量）。
只要挑一个操作，让它的 waiter 落在某个载体缓冲区**内部**，就能被完整改写。

下一步：把 `do_futex` 各分支的 waiter 偏移逐个反汇编算出来，和上表比对。

---

## 对 exploit 的直接意义

我们伪造的 `rt_mutex` 必须保证 `wait_lock`（**偏移 0x00，8 字节**）在链读取它的那一刻
处于 `owner == next` 状态；全 0 即可满足。

真机上最可能的破坏源：假锁若压在 `sendmsg` 内核栈帧里被内核写入的字段上
（`msg_name` / `msg_control` 指针、`iovstack[]` 的 iovec 内容），
这些值非零，`owner != next`，trylock 必然失败。

## 下一步

1. 在 QEMU 里复刻真机的栈载体几何，确认哪些偏移会保持 `wait_lock == 0`；
2. 回到 SH-04L，让载体在**链读取之前**把假锁前 8 字节写 0（且不被后续写入破坏）；
3. 观察是否还卡死 —— 若不卡死，就说明自旋点已排除，可以继续走后面的分支。
