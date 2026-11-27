# pselect 载体够不到 futex waiter —— SH-04L 4.14.190 上的确定性结论

日期：2026-11-27
结论：**A 树（pselect 载体）在本机内核上结构性不可行**，不是参数没调对。
依据：设备内核 `build-out/vmlinux` 反汇编 + 源码 `fs/select.c`，与运行时打点一致，无需再重启验证。

---

## 1. 参考系

设 `U` = 进入 `el0_svc` 之前的 sp（即 `summary` 里 "waiter T-0x2d0" 用的那个 T）。
`el0_svc` 自己压 0x140 字节的返回帧，故进入 C 函数时 `sp = U - 0x140`。

## 2. futex 侧：waiter 在 U-0x2d0

反汇编（`kernel.elf`，base 0xffffff8008080000）：

| 函数 | 帧 | 说明 |
|---|---|---|
| `sys_futex` @ `0xffffff800817ae08` | `sub sp,sp,#0x70` | |
| `do_futex` @ `0xffffff8008177018` | `sub sp,sp,#0x1f0`，`add x29,sp,#0x190` | |

```
sp(do_futex) = (U-0x140) - 0x70 - 0x1f0 = U - 0x3a0
waiter       = sp(do_futex) + 0xd0      = U - 0x2d0   ← 与既有实测完全一致
waiter->task = U - 0x2a0   (0x30)
waiter->lock = U - 0x298   (0x38)
waiter->prio = U - 0x290   (0x40)
```
（`target.h` 注释里 `sub x2,x29,#0xc0`、`x29=sp+0x190` → `sp+0xd0` 也对得上。）

## 3. pselect 侧：stack_fds 在 U-0x190

| 函数 | 帧 | 说明 |
|---|---|---|
| `sys_pselect6` @ `0xffffff8008298b98` | `sub sp,sp,#0xa0` | 直接 `bl core_sys_select`，中间没有 `do_pselect` |
| `core_sys_select` @ `0xffffff8008297fd8` | `sub sp,sp,#0x1c0` | `add x21,sp,#0x50` → `stack_fds = sp+0x50` |

`fs/select.c:610` 的 `stack_fds` 就是它；第二个 `stack_fds`（`select.c:1205`）属于
`compat_core_sys_select`，64 位进程走不到。

n=320（`PSELECT_ROUTE_NFDS`）→ `size = 0x28`（5 个字）：

```
sp(core_sys_select) = (U-0x140) - 0xa0 = U - 0x1e0
stack_fds           = sp + 0x50        = U - 0x190
fds.in   (5 字) = U-0x190   ← fake_w0 落这里
fds.out  (5 字) = U-0x168
fds.ex   (5 字) = U-0x140   ← init_task / fake_lock / 3 落这里
fds.res_*        = U-0x118 / U-0x0f0 / U-0x0c8
```
`core_sys_select` 里最低的一次写是 `stp x28,x26,[sp,#8]` = **U-0x1d8**。

## 4. 差 0x160，且不可挽回

```
需要 ex[0] 落在          U-0x2a0   (waiter->task)
实际 ex[0] 落在          U-0x140
偏差                     0x160
pselect 能写到的最低地址  U-0x1d8   （仍比 U-0x2a0 高 0xf8）
```

waiter 比 `core_sys_select` 的整个帧**更深**，所以从 pselect 这条调用路径上，
无论怎么调 `n`（只改 `size`，只会让 in/out/ex 往高地址走）、怎么摆 fd_set 顺序，
**都不可能写到 waiter 的 `task`/`lock`/`prio`**。

## 5. 这解释了此前所有"诡异"现象

| 现象 | 解释 |
|---|---|
| `GL_OWNER0` / `GL_W0PRIO` 完全无效 | 页里那些字段根本没被内核读到 |
| `GLIDE_LOCK_BUSY=1` 与默认表现完全相同 | 同上 |
| `GL_LOCKBAD=1`（waiter->lock 换成 `0xdead…`）**没有立刻 panic** | fd_set 的值没落到 `waiter->lock`，链没解引用它 |
| 死法是 ~25–35s 后的看门狗重启，不是立刻 oops | 链走的是**真正的** `pi_state->pi_mutex`：`pi_blocked_on` 仍指向已出队但未清零的栈 waiter，`rt_mutex_adjust_prio_chain` 在 [7] 把它重新 `rt_mutex_enqueue` 进真锁的树里 → 死锁/活锁 → 软锁死 |
| pselect 一直不返回、主线程 5s 后也不再打点 | 真 futex rt_mutex 被搅坏，整机连带卡死 |

## 6. 因此正确的架构

> **用 B 树的 `sendmsg` 载体做栈写，A 树的页内 fake_lock/fake_task/fake_fops + rb_erase 写原语保留。**

`sendmsg` 的帧足够深：实测 `ctl` 在 `U-0x350`、`iovstack` 在 `U-0x328`、`address` 在 `U-0x2a8`，
覆盖 `waiter->task/lock/prio`（`U-0x2a0` / `U-0x298` / `U-0x290`）。
B 树已经证明载体能命中这些槽（`x24 == fl`，`fl` = `U-0x350` / `U-0x328` / `U-0x280`）。

最小改动：`do_pselect_fake_lock_route()` 换成 `do_sendmsg_fake_lock_route()`，
把 `init_task / fake_lock / 3` 三个字用 cmsg 写进 `U-0x2a0 / U-0x298 / U-0x290`，
其余（`punch_consume_go` → consumer `sched_setattr` → 链 → `rb_erase` 写
`ashmem_misc.fops`）保持不变。

## 7. 复现/核验命令

```sh
# 反汇编（构建机 VM）
~/kbuild/tools/gdbm/usr/bin/gdb-multiarch -batch -q \
  -ex "file ~/kbuild/boot/kernel.elf" \
  -ex "disassemble core_sys_select" -ex "disassemble sys_pselect6" \
  -ex "disassemble do_futex" -ex "disassemble sys_futex"
```
见 `tasks/150_selectframe.sh`、`tasks/151_pselectframe.sh`。

## 8. 附：本轮已加的运行期旋钮（留作后续二分用）

`ghostlock-sh04l-build/src/util.c` 的 `prepare_skb_payload()`：

| 变量 | 作用 |
|---|---|
| `GL_DELTA=<n>` | 覆盖 `SKB_DATA_DELTA`（默认 -0xe80） |
| `GL_OWNER0=1` | `fake_lock->owner = 0`（链在 [9] 直接返回） |
| `GL_W0PRIO=<n>` | 覆盖 fake_w0 的 prio（默认 130） |
| `GL_LOCKBAD=1` | 把 `fake_lock` 换成 `0xdead…`，当"链是否真的走到 [5]"的时延判据 |
| `SKIP_CHAIN=1` | 不触发 consumer（已验证 3/3 稳定） |

判据约定：**立刻 panic（<2s）= 链走到了；~25s 后看门狗重启 = 没走到 / 卡在别处。**
