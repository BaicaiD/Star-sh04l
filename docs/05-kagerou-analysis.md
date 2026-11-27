# Kagerou (GhostLock) 方法 → SH-04L 可行性对照

## 1. 它怎么打（CVE-2026-43499）

```
① pselect6(nfds=320) 把 3×5 个 word 的 fd_set 拷到内核栈的 stack_fds[256B]
② 同一线程随后进 futex 的 PI 路径，rt_mutex_waiter 正好落在刚被 pselect 写过的栈槽上
③ PI 链 walk 时 waiter 被"回滚"释放（-EDEADLK 路径），但 task->pi_blocked_on 仍指着它
   → 悬空指针，指向的栈内容 = 我们第 ① 步塞进去的 fd_set 字节
④ 重新触发 PI 链，内核按 fake waiter 的 rb_node/task/lock 做 rebalance
   → 对任意地址写任意值（Write1: selinux_enforcing=0，Write2: task->cred=init_cred）
⑤ 拿到 root 后走 configfs/ashmem → pipe physrw → UMH 或直接 ksud late-load
```

关键：**偏移全部写死在各设备的 `offsets.h` 里**，运行时按 `uname -r` 选表。

## 2. 它与 aresin fork 的关系

- Kagerou = 工程化版本：设备表、运行时符号解析、pipe physrw、UMH。
- 主体面向 **4.19 / 6.1 / 6.6 / 6.12**；4.14 的 core 在 `ghostlock-aresin-main`（4.14.186 已验证）。
- 已有 **Sharp AQUOS R5G（4.19.125-perf）** 条目，说明 Sharp 设备在支持范围内。

## 3. SH-04L 要填什么

### 3.1 结构体偏移（我这边已精确，可直接映射）

| Kagerou 字段 | SH-04L 值 |
|---|---|
| task_prio / task_normal_prio | 0xa8 / 0xb0 |
| task_sched_task_group | 0x3e8 |
| task_pi_lock / pi_waiters | 0x8c4 / 0x8d0 |
| task_pi_top_task / pi_blocked_on | 0x8e0 / 0x8e8 |
| task_pid / tgid / real_parent | 0x650 / 0x654 / 0x660 |
| task_atomic_flags | 0x618 |
| task_real_cred / cred | 0x7f8 / 0x800 |
| task_comm | 0x808 |
| task_tasks | 0x550 |
| task_seccomp | 0x8a0 |
| mm_owner | 0x328 |
| waiter_compact | **0**（4.14.190 有 `deadline`，waiter 80B；R5G 是 1/72B） |

4.14 的 fake waiter 词表（waiter 落在 word 2 时）：
`2=tree_pc 3=tree_right 4=tree_left 5=pi_pc 6=pi_right 7=pi_left 8=task 9=lock 10=prio 11=deadline`
全部落在 pselect 可控区（word 0–14）内，比 6.x 的 14 word 布局更宽松。

### 3.2 全局符号（仍缺，必须来自 SH-04L kallsyms）

`init_task`、`init_cred`、`root_task_group`、`selinux_enforcing`、`kptr_restrict`、
`security_hook_heads`、`kmalloc_caches`、`anon_pipe_buf_ops`、`ashmem_*`（6 个）、
`configfs_*`、`copy_splice_read`、`noop_llseek`、`slide_*` 等，约 28 个。

Kagerou 的做法：`tools/extract_target.py` 从 boot.img 的 kallsyms 直接抠；
SH-04L 的 boot.img 我们还没有，所以这 28 个仍是硬缺口。

### 3.3 两个必须实测的值

| 值 | 为什么 | 怎么拿 |
|---|---|---|
| `kernel_phys_load` | bootloader 决定，不在 boot.img/DT 里 | 同型号已 root 的机器上 `grep "Kernel code" /proc/iomem` |
| `PSELECT_SHIFT` / waiter word | 由编译器栈布局决定（PGO/LTO 影响），猜错 = panic | 已 root 机器上 kprobe `do_select`/`rt_mutex_wait_proxy_lock`，或 QEMU 试 |

## 4. 结论

- **方法可用**：同一个 CVE，4.14 在影响范围内，aresin fork 已经验证 4.14.186。
- **代码不能直接跑**：Kagerou 核心是 4.19+/6.x，4.14 要用 aresin 的 core，
  再把 Kagerou 的设备表/字段命名套上去（工作量≈移植一个 device entry）。
- **瓶颈没变**：28 个 kallsyms 符号 + `kernel_phys_load` + `PSELECT_SHIFT`，
  前两个都需要 SH-04L 的 boot.img 或一次 root。
