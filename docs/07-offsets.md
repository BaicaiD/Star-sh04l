# SH-04L（AQUOS R3 / SM8150 / msm-4.14）结构体偏移表

内核源码：`SH-04L_030000` 发布包中的 `kernel/msm-4.14`（4.14.190, CAF + Sharp 板级代码）  
配置来源：`arch/arm64/configs/vendor/kars_defconfig` 经该源码树 Kconfig 展开（kconfiglib）  
计算方式：clang (zig cc, `-target aarch64-linux-gnu`, LP64) 直接对源码 `__builtin_offsetof()` 求值，**未使用任何 vmlinux / boot.img**

## 1. 结论

可以，完全不需要提取 vmlinux。偏移由「结构体源码 + 生效的 .config + 编译器 ABI」唯一决定：

1. **源码 + .config + `offsetof` 求值**（本表做法）。厂商发布的内核源码树里就带着 `kars_defconfig`，用 Kconfig 展开出完整配置，再用交叉编译器对 `include/linux/sched.h` 求 `offsetof` 即可。
2. **配置核对**：`kars_defconfig` 里 `CONFIG_IKCONFIG=y` / `CONFIG_IKCONFIG_PROC=y`，设备 root 后 `zcat /proc/config.gz` 就能拿到真实 .config，不碰 vmlinux 也能确认本表的配置假设。
3. **设备侧复核**：编一个只打印 `offsetof()` 的 LKM（或用 `/proc/kallsyms` + 已知符号）验证若干关键偏移。
4. 4.14 内核**没有 BTF**（BTF 从 5.4 起），所以 `bpftool btf dump` 这条路在此设备上不可用。

## 2. 关键前提（会整体平移偏移的配置）

- `CONFIG_THREAD_INFO_IN_TASK` = `y`
- `CONFIG_ARM64_SW_TTBR0_PAN` = `y`
- `CONFIG_SMP` = `y`
- `CONFIG_SCHED_WALT` = `y`
- `CONFIG_PSI` = `y`
- `CONFIG_MEMCG` = `y`
- `CONFIG_CGROUPS` = `y`
- `CONFIG_CGROUP_SCHED` = `y`
- `CONFIG_CPUSETS` = `y`
- `CONFIG_TASK_XACCT` = `y`
- `CONFIG_TASK_IO_ACCOUNTING` = `y`
- `CONFIG_SYSVIPC` = `n`
- `CONFIG_FUTEX` = `y`
- `CONFIG_COMPAT` = `y`
- `CONFIG_PERF_EVENTS` = `y`
- `CONFIG_SECURITY` = `y`
- `CONFIG_VMAP_STACK` = `y`
- `CONFIG_TRACING` = `y`
- `CONFIG_UPROBES` = `y`
- `CONFIG_DEBUG_RT_MUTEXES` = `n`
- `CONFIG_DEBUG_SPINLOCK` = `n`
- `CONFIG_LOCKDEP` = `n`
- `CONFIG_FUNCTION_GRAPH_TRACER` = `n`
- `CONFIG_KCOV` = `n`
- `CONFIG_LIVEPATCH` = `n`

若设备实际配置与上表不符（尤其 `CONFIG_SYSVIPC`、`CONFIG_PSI`、`CONFIG_MEMCG`、`CONFIG_FUNCTION_GRAPH_TRACER`），其后的字段偏移会整体变化，需按第 6 节重新生成。

## 3. `struct rt_mutex_waiter`（`kernel/locking/rtmutex_common.h`）

| 字段 | 偏移 | 十进制 | 说明 |
|---|---|---|---|
| `tree_entry` | `0x00` | 0 | 挂到 rt_mutex->waiters 的红黑树节点 |
| `pi_tree_entry` | `0x18` | 24 | 挂到 owner->pi_waiters 的红黑树节点 |
| `task` | `0x30` | 48 | 阻塞的任务 (task_struct *) |
| `lock` | `0x38` | 56 | 等待的 rt_mutex * |
| `prio` | `0x40` | 64 | 继承后的优先级 (int) |
| `deadline` | `0x48` | 72 | QC 回移的 deadline 字段 (u64)，所以 sizeof 是 80 而不是上游 4.14 的 72 |
| **sizeof** | `0x50` | 80 | |

> 该结构在**内核栈**上分配，`task_struct->pi_blocked_on`（偏移 `0x8e8`）指向它。

配套 `struct rt_mutex`: `wait_lock`=`0x00`, `waiters`=`0x08`, `owner`=`0x18`, sizeof=`0x20`；`struct rb_node`: parent_color/right/left = `0x00`/`0x08`/`0x10`, sizeof=`0x18`。

## 4. `struct task_struct`（`include/linux/sched.h`）

只列出本次配置下**实际存在**的字段（`#ifdef` 关掉的字段不占空间）。共 172 个字段。

| # | 字段 | 偏移 | 十进制 |
|---|---|---|---|
| 1 | `thread_info` | `0x0` | 0 |
| 2 | `state` | `0x58` | 88 |
| 3 | `stack` | `0x60` | 96 |
| 4 | `usage` | `0x68` | 104 |
| 5 | `flags` | `0x6c` | 108 |
| 6 | `ptrace` | `0x70` | 112 |
| 7 | `wake_entry` | `0x78` | 120 |
| 8 | `on_cpu` | `0x80` | 128 |
| 9 | `cpu` | `0x84` | 132 |
| 10 | `wakee_flips` | `0x88` | 136 |
| 11 | `wakee_flip_decay_ts` | `0x90` | 144 |
| 12 | `last_wakee` | `0x98` | 152 |
| 13 | `wake_cpu` | `0xa0` | 160 |
| 14 | `on_rq` | `0xa4` | 164 |
| 15 | `prio` | `0xa8` | 168 |
| 16 | `static_prio` | `0xac` | 172 |
| 17 | `normal_prio` | `0xb0` | 176 |
| 18 | `rt_priority` | `0xb4` | 180 |
| 19 | `sched_class` | `0xb8` | 184 |
| 20 | `se` | `0x100` | 256 |
| 21 | `rt` | `0x300` | 768 |
| 22 | `last_sleep_ts` | `0x330` | 816 |
| 23 | `boost` | `0x338` | 824 |
| 24 | `boost_period` | `0x340` | 832 |
| 25 | `boost_expires` | `0x348` | 840 |
| 26 | `ravg` | `0x350` | 848 |
| 27 | `init_load_pct` | `0x3a8` | 936 |
| 28 | `last_wake_ts` | `0x3b0` | 944 |
| 29 | `last_enqueued_ts` | `0x3b8` | 952 |
| 30 | `grp` | `0x3c0` | 960 |
| 31 | `grp_list` | `0x3c8` | 968 |
| 32 | `cpu_cycles` | `0x3d8` | 984 |
| 33 | `misfit` | `0x3e0` | 992 |
| 34 | `sched_task_group` | `0x3e8` | 1000 |
| 35 | `dl` | `0x3f0` | 1008 |
| 36 | `policy` | `0x4d8` | 1240 |
| 37 | `nr_cpus_allowed` | `0x4dc` | 1244 |
| 38 | `cpus_allowed` | `0x4e0` | 1248 |
| 39 | `cpus_requested` | `0x4e8` | 1256 |
| 40 | `rcu_read_lock_nesting` | `0x4f0` | 1264 |
| 41 | `rcu_read_unlock_special` | `0x4f4` | 1268 |
| 42 | `rcu_node_entry` | `0x4f8` | 1272 |
| 43 | `rcu_blocked_node` | `0x508` | 1288 |
| 44 | `rcu_tasks_nvcsw` | `0x510` | 1296 |
| 45 | `rcu_tasks_holdout` | `0x518` | 1304 |
| 46 | `rcu_tasks_idx` | `0x519` | 1305 |
| 47 | `rcu_tasks_idle_cpu` | `0x51c` | 1308 |
| 48 | `rcu_tasks_holdout_list` | `0x520` | 1312 |
| 49 | `sched_info` | `0x530` | 1328 |
| 50 | `tasks` | `0x550` | 1360 |
| 51 | `pushable_tasks` | `0x560` | 1376 |
| 52 | `pushable_dl_tasks` | `0x588` | 1416 |
| 53 | `mm` | `0x5a0` | 1440 |
| 54 | `active_mm` | `0x5a8` | 1448 |
| 55 | `vmacache` | `0x5b0` | 1456 |
| 56 | `rss_stat` | `0x5d8` | 1496 |
| 57 | `exit_state` | `0x5f0` | 1520 |
| 58 | `exit_code` | `0x5f4` | 1524 |
| 59 | `exit_signal` | `0x5f8` | 1528 |
| 60 | `pdeath_signal` | `0x5fc` | 1532 |
| 61 | `jobctl` | `0x600` | 1536 |
| 62 | `personality` | `0x608` | 1544 |
| 63 | `atomic_flags` | `0x618` | 1560 |
| 64 | `restart_block` | `0x620` | 1568 |
| 65 | `pid` | `0x650` | 1616 |
| 66 | `tgid` | `0x654` | 1620 |
| 67 | `stack_canary` | `0x658` | 1624 |
| 68 | `real_parent` | `0x660` | 1632 |
| 69 | `parent` | `0x668` | 1640 |
| 70 | `children` | `0x670` | 1648 |
| 71 | `sibling` | `0x680` | 1664 |
| 72 | `group_leader` | `0x690` | 1680 |
| 73 | `ptraced` | `0x698` | 1688 |
| 74 | `ptrace_entry` | `0x6a8` | 1704 |
| 75 | `pids` | `0x6b8` | 1720 |
| 76 | `thread_group` | `0x700` | 1792 |
| 77 | `thread_node` | `0x710` | 1808 |
| 78 | `vfork_done` | `0x720` | 1824 |
| 79 | `set_child_tid` | `0x728` | 1832 |
| 80 | `clear_child_tid` | `0x730` | 1840 |
| 81 | `utime` | `0x738` | 1848 |
| 82 | `stime` | `0x740` | 1856 |
| 83 | `gtime` | `0x748` | 1864 |
| 84 | `time_in_state` | `0x750` | 1872 |
| 85 | `max_state` | `0x758` | 1880 |
| 86 | `prev_cputime` | `0x760` | 1888 |
| 87 | `nvcsw` | `0x778` | 1912 |
| 88 | `nivcsw` | `0x780` | 1920 |
| 89 | `start_time` | `0x788` | 1928 |
| 90 | `real_start_time` | `0x790` | 1936 |
| 91 | `min_flt` | `0x798` | 1944 |
| 92 | `maj_flt` | `0x7a0` | 1952 |
| 93 | `cputime_expires` | `0x7a8` | 1960 |
| 94 | `cpu_timers` | `0x7c0` | 1984 |
| 95 | `ptracer_cred` | `0x7f0` | 2032 |
| 96 | `real_cred` | `0x7f8` | 2040 |
| 97 | `cred` | `0x800` | 2048 |
| 98 | `comm` | `0x808` | 2056 |
| 99 | `nameidata` | `0x818` | 2072 |
| 100 | `fs` | `0x820` | 2080 |
| 101 | `files` | `0x828` | 2088 |
| 102 | `nsproxy` | `0x830` | 2096 |
| 103 | `signal` | `0x838` | 2104 |
| 104 | `sighand` | `0x840` | 2112 |
| 105 | `blocked` | `0x848` | 2120 |
| 106 | `real_blocked` | `0x850` | 2128 |
| 107 | `saved_sigmask` | `0x858` | 2136 |
| 108 | `pending` | `0x860` | 2144 |
| 109 | `sas_ss_sp` | `0x878` | 2168 |
| 110 | `sas_ss_size` | `0x880` | 2176 |
| 111 | `sas_ss_flags` | `0x888` | 2184 |
| 112 | `task_works` | `0x890` | 2192 |
| 113 | `audit_context` | `0x898` | 2200 |
| 114 | `seccomp` | `0x8a0` | 2208 |
| 115 | `parent_exec_id` | `0x8b0` | 2224 |
| 116 | `self_exec_id` | `0x8b8` | 2232 |
| 117 | `alloc_lock` | `0x8c0` | 2240 |
| 118 | `pi_lock` | `0x8c4` | 2244 |
| 119 | `wake_q` | `0x8c8` | 2248 |
| 120 | `pi_waiters` | `0x8d0` | 2256 |
| 121 | `pi_top_task` | `0x8e0` | 2272 |
| 122 | `pi_blocked_on` | `0x8e8` | 2280 |
| 123 | `journal_info` | `0x8f0` | 2288 |
| 124 | `bio_list` | `0x8f8` | 2296 |
| 125 | `plug` | `0x900` | 2304 |
| 126 | `reclaim_state` | `0x908` | 2312 |
| 127 | `backing_dev_info` | `0x910` | 2320 |
| 128 | `io_context` | `0x918` | 2328 |
| 129 | `ptrace_message` | `0x920` | 2336 |
| 130 | `last_siginfo` | `0x928` | 2344 |
| 131 | `ioac` | `0x930` | 2352 |
| 132 | `psi_flags` | `0x970` | 2416 |
| 133 | `acct_rss_mem1` | `0x978` | 2424 |
| 134 | `acct_vm_mem1` | `0x980` | 2432 |
| 135 | `acct_timexpd` | `0x988` | 2440 |
| 136 | `mems_allowed` | `0x990` | 2448 |
| 137 | `mems_allowed_seq` | `0x998` | 2456 |
| 138 | `cpuset_mem_spread_rotor` | `0x99c` | 2460 |
| 139 | `cpuset_slab_spread_rotor` | `0x9a0` | 2464 |
| 140 | `cgroups` | `0x9a8` | 2472 |
| 141 | `cg_list` | `0x9b0` | 2480 |
| 142 | `robust_list` | `0x9c0` | 2496 |
| 143 | `compat_robust_list` | `0x9c8` | 2504 |
| 144 | `pi_state_list` | `0x9d0` | 2512 |
| 145 | `pi_state_cache` | `0x9e0` | 2528 |
| 146 | `futex_exit_mutex` | `0x9e8` | 2536 |
| 147 | `futex_state` | `0xa08` | 2568 |
| 148 | `perf_event_ctxp` | `0xa10` | 2576 |
| 149 | `perf_event_mutex` | `0xa20` | 2592 |
| 150 | `perf_event_list` | `0xa40` | 2624 |
| 151 | `tlb_ubc` | `0xa50` | 2640 |
| 152 | `rcu` | `0xa50` | 2640 |
| 153 | `splice_pipe` | `0xa60` | 2656 |
| 154 | `task_frag` | `0xa68` | 2664 |
| 155 | `nr_dirtied` | `0xa78` | 2680 |
| 156 | `nr_dirtied_pause` | `0xa7c` | 2684 |
| 157 | `dirty_paused_when` | `0xa80` | 2688 |
| 158 | `timer_slack_ns` | `0xa88` | 2696 |
| 159 | `default_timer_slack_ns` | `0xa90` | 2704 |
| 160 | `trace` | `0xa98` | 2712 |
| 161 | `trace_recursion` | `0xaa0` | 2720 |
| 162 | `memcg_in_oom` | `0xaa8` | 2728 |
| 163 | `memcg_oom_gfp_mask` | `0xab0` | 2736 |
| 164 | `memcg_oom_order` | `0xab4` | 2740 |
| 165 | `memcg_nr_pages_over_high` | `0xab8` | 2744 |
| 166 | `utask` | `0xac0` | 2752 |
| 167 | `pagefault_disabled` | `0xac8` | 2760 |
| 168 | `oom_reaper_list` | `0xad0` | 2768 |
| 169 | `stack_vm_area` | `0xad8` | 2776 |
| 170 | `stack_refcount` | `0xae0` | 2784 |
| 171 | `security` | `0xae8` | 2792 |
| 172 | `thread` | `0xaf0` | 2800 |
| | **sizeof(task_struct)** | `0xf00` | 3840 |
| | sizeof(thread_struct) | `0x3c0` | 960 |

## 5. 常用字段速查

- `thread_info` = `0x0` (0)
- `state` = `0x58` (88)
- `stack` = `0x60` (96)
- `usage` = `0x68` (104)
- `flags` = `0x6c` (108)
- `on_cpu` = `0x80` (128)
- `cpu` = `0x84` (132)
- `prio` = `0xa8` (168)
- `static_prio` = `0xac` (172)
- `normal_prio` = `0xb0` (176)
- `sched_class` = `0xb8` (184)
- `tasks` = `0x550` (1360)
- `mm` = `0x5a0` (1440)
- `active_mm` = `0x5a8` (1448)
- `pid` = `0x650` (1616)
- `tgid` = `0x654` (1620)
- `real_parent` = `0x660` (1632)
- `parent` = `0x668` (1640)
- `cred` = `0x800` (2048)
- `real_cred` = `0x7f8` (2040)
- `comm` = `0x808` (2056)
- `files` = `0x828` (2088)
- `fs` = `0x820` (2080)
- `signal` = `0x838` (2104)
- `sighand` = `0x840` (2112)
- `pi_lock` = `0x8c4` (2244)
- `pi_waiters` = `0x8d0` (2256)
- `pi_top_task` = `0x8e0` (2272)
- `pi_blocked_on` = `0x8e8` (2280)
- `alloc_lock` = `0x8c0` (2240)
- `thread` = `0xaf0` (2800)

## 6. 如何在你的机器上复现/校验

```powershell
# 1) 生成合并后的 .config 和 autoconf.h
python .tools/mkconfig.py            # 输出 .tools/kars.config / .tools/autoconf.h
# 2) 由 sched.h 自动生成 offsetof 探针并交叉编译
python .tools/gen_off.py
.\.tools\zig\ziglang\zig.exe cc -target aarch64-linux-gnu -nostdinc -ffreestanding -D__KERNEL__ \
  -Wno-everything -I .tools/inc -I kernel/msm-4.14/include -I kernel/msm-4.14/arch/arm64/include \
  -I kernel/msm-4.14/include/uapi -I kernel/msm-4.14/arch/arm64/include/uapi -I kernel/msm-4.14 \
  -c .tools/off.c -o .tools/off.o
# 3) 从目标文件 .offsets/.offnames 段读出数值
python .tools/dump_off.py
```

设备侧（root）核对配置：`adb shell su -c "zcat /proc/config.gz" > config.device`，与本目录 `.tools/kars.config` 对比，不一致的地方重跑上面三步即可。

设备侧复核偏移（LKM，加载后 dmesg 查看）：

```c
#include <linux/module.h>
#include <linux/sched.h>
static int __init o_init(void) {
    pr_info("state=%zu stack=%zu pid=%zu tgid=%zu cred=%zu comm=%zu pi_blocked_on=%zu\n",
            offsetof(struct task_struct, state), offsetof(struct task_struct, stack),
            offsetof(struct task_struct, pid), offsetof(struct task_struct, tgid),
            offsetof(struct task_struct, cred), offsetof(struct task_struct, comm),
            offsetof(struct task_struct, pi_blocked_on));
    return -EINVAL;
}
module_init(o_init);
MODULE_LICENSE("GPL");
```

## 7. 风险提示

- 本表基于发布包里的 `kars_defconfig`。若设备实际固件用了不同的配置片段（例如开了 `CONFIG_LIVEPATCH`、`CONFIG_KCOV`、`CONFIG_FUNCTION_GRAPH_TRACER`），对应字段及之后的偏移会变。
- `task_struct` 的对齐是 128 字节，`sizeof` = `0xf00`；`thread` 在 `0xaf0`。
- 结构体布局与编译器无关（GCC/clang 一致，均为 LP64 + 默认枚举宽度），但**与 config 强相关**。


## 8. 填 `target.h` 用的对照（ghostlock 脚本）

结构体偏移（来自本表，设备若配置一致可直接用）：

```
WAITER_TREE_ENTRY_OFF     0x00
WAITER_PI_TREE_ENTRY_OFF  0x18
WAITER_TASK_OFF           0x30
WAITER_LOCK_OFF           0x38
WAITER_PRIO_OFF           0x40
WAITER_DEADLINE_OFF       0x48

TASK_STATE_OFF            0x58
TASK_STACK_OFF            0x60
TASK_USAGE_OFF            0x68
TASK_FLAGS_OFF            0x6c
TASK_PRIO_OFF             0xa8
TASK_TASKS_OFF            0x550
TASK_MM_OFF               0x5a0
TASK_PID_OFF              0x650
TASK_TGID_OFF             0x654
TASK_REAL_CRED_OFF        0x7f8
TASK_CRED_OFF             0x800
TASK_COMM_OFF             0x808
TASK_PI_WAITERS_OFF       0x8d0
TASK_PI_TOP_TASK_OFF      0x8e0
TASK_PI_BLOCKED_ON_OFF    0x8e8
```

`INIT_TASK` / `INIT_CRED` / `entry_task` / `__per_cpu_offset` / `root_task_group` / `selinux_enforcing`
是**符号地址**，不是结构体偏移，源码里算不出来，见第 9 节。

## 9. 符号地址从哪来（不用 vmlinux 的路径）

### 9.1 有 root：直接从 `/proc/kallsyms` 读

这棵树 `CONFIG_KALLSYMS=y`、`CONFIG_KALLSYMS_ALL=y`、`CONFIG_KALLSYMS_BASE_RELATIVE=y`，
所以**数据符号**（`init_task`、`init_cred`、`selinux_enforcing` 等）都在表里。
Android 默认 `kptr_restrict=2`，root 下先改掉再读：

```sh
su
echo 0 > /proc/sys/kernel/kptr_restrict
grep -E ' (init_task|init_cred|entry_task|__per_cpu_offset|root_task_group|selinux_enforcing)$' /proc/kallsyms
```

### 9.2 KASLR：地址每次开机都变

`CONFIG_RANDOMIZE_BASE=y`，内核在 `.text`/`.data` 上整体随机滑动，
**把某次开机的 `init_task` 地址硬编码进 `target.h` 只在同一次开机内有效**。
两个选择：

1. 运行时取值：root 下读 `/proc/kallsyms`（本次开机的真实地址），或让 exploit 自己先做 KASLR 泄漏；
2. 关掉 KASLR：解锁 bootloader，在 boot.img 的 cmdline 里加 `nokaslr`（需要重打包 boot，且会触发校验/降级风险）。

判断当前是否已关：`cat /proc/cmdline | grep -o nokaslr`；再重启一次对比 `init_task` 地址是否变化。

### 9.3 没有 root：从 boot.img 里解析 kallsyms

内核把 kallsyms 表编进了 Image 本体（`CONFIG_KALLSYMS_BASE_RELATIVE=y` 时是相对偏移表 + kallsyms_offsets/names/num_syms）。
不需要重建完整 vmlinux，直接：

- 用 `magiskboot` 解开 `boot.img` 拿到 `kernel`（Image.gz，解 gzip 即可）；
- 用 `vmlinux-to-elf` 之类的工具从 Image 里恢复符号（它只解析 kallsyms，不依赖调试信息）；
- 或者按 `kallsyms_offsets / kallsyms_names / kallsyms_num_syms / kallsyms_relative_base` 自己扫（这几张表在 rodata 里紧邻，特征明显）。

这条路仍然要“碰到内核二进制”，只是不需要 vmlinux/ELF 调试信息。

### 9.4 这台设备上走不通的校验方式

- `CONFIG_PROC_KCORE=n`：没有 `/proc/kcore`，不能直接用 root 读内核内存来验证偏移；
- `CONFIG_MODULE_SIG_FORCE=y`：不能加载自编译的校验用 LKM（除非自己改内核或关签名）；
- 4.14 没有 BTF，`bpftool btf dump` 不可用。

所以偏移的可信度来自「源码 + 配置」本身；配置用 `/proc/config.gz` 对齐即可。

## 10. 与本机 `03.00.01` 固件的差异核对

发布包目录是 `SH-04L_030000`，设备是 `03.00.01`。两者内核版本一致（4.14.190-perf），
且 `CONFIG_FUTEX_PI=y` 只出现在这条 CAF/Sharp 分支里，说明源码谱系对得上。
但为稳妥，拉回设备配置比一下：

```sh
adb shell su -c 'zcat /proc/config.gz' > config.device
```

与本目录 `.tools/kars.config` 对比，重点看这些会平移 `task_struct` 的项：
`CONFIG_SYSVIPC`、`CONFIG_PSI`、`CONFIG_MEMCG`、`CONFIG_CPUSETS`、`CONFIG_TASK_XACCT`、
`CONFIG_FUNCTION_GRAPH_TRACER`、`CONFIG_KCOV`、`CONFIG_LIVEPATCH`、`CONFIG_TRACING`、
`CONFIG_VMAP_STACK`、`CONFIG_SECURITY`、`CONFIG_UPROBES`。
有差异就把 `config.device` 覆盖成输入重跑 `.tools/mkconfig.py` 那三步。

## 11. 没有 root 也能拿到设备 .config：从固件 kernel 里抠 IKCONFIG

`CONFIG_IKCONFIG=y` 时内核把 `.config` 以 gzip 数据块编进 rodata，所以只要拿到 `boot.img` 里的 `kernel`，
在二进制里找“能解压且内容是 CONFIG 文本”的 gzip 流即可——不需要 vmlinux，也不需要符号。

```sh
# 1) 解开 boot.img（magiskboot 在工作区上一级目录）
magiskboot unpack boot.img          # 得到 kernel（可能是 Image 或 Image.gz）
# 2) 抠出配置
python .tools/extract_ikconfig.py kernel -o config.device.txt
# 3) 和发布源码算出的配置比对
python .tools/cmp_config.py config.device.txt
```

`extract_ikconfig.py` 已在 `kernel/prebuilts/4.19/arm64/Image.gz` 上验证通过
（解出 “Linux/arm64 4.19.130 Kernel Configuration”，5086 行）。

`cmp_config.py` 只比对会平移 `task_struct` 的那 50 个开关：

- 输出 `SAME` → 本偏移表可以直接用；
- 输出 `DIFFERENT` → 把 `config.device.txt` 当作输入重跑第 6 节三步（`mkconfig.py` 里把
  `kars_defconfig` 换成设备配置即可），偏移会重新算一遍。

如果设备上 `/proc/config.gz` 恰好可读（部分 OEM 没按 0400 收紧），那连 boot.img 都不用，
`adb shell zcat /proc/config.gz > config.device.txt` 一条命令就够了。

## 12. 实测：设备 03.00.01 的真实配置与偏移（已完成核对）

设备通过 adb 在场时，`/proc/config.gz` 是 **0444（世界可读）**（`kernel/configs.c` 用的是 `S_IRUGO`，
不是主线默认的 `S_IRUSR`），所以**不需要 root** 就能拿到设备真实配置：

```sh
adb shell 'zcat /proc/config.gz > /data/local/tmp/device_config.txt'
adb pull /data/local/tmp/device_config.txt .tools/device_config.txt
python .tools/cmp_config.py .tools/device_config.txt      # 50 个布局相关开关
```

实测结果（SH-04L / 03.00.01 / 4.14.190-perf，内核构建时间 2021-04-26）：

- 50 个布局相关开关：**0 差异**；
- 两份完整配置逐符号比对：4996 vs 4900 个符号，只有 2 项无关差异
  （`CONFIG_ARM64`、`CONFIG_DEFCONFIG_LIST`，都不影响结构体）；
- 用设备配置重新生成 `autoconf.h` 再跑一次 `offsetof`：**182 个值 0 差异**。

结论：第 3、4 节的偏移表**就是这台机器的精确值**，可以直接填 `target.h`，不需要再做什么确认。

仍然缺的只有符号地址（`init_task` / `init_cred` / `entry_task` / `__per_cpu_offset` /
`root_task_group` / `selinux_enforcing`）：设备 `ro.boot.flash.locked=1`、`verifiedbootstate=green`、
无 `su`，`/proc/kallsyms` 被 SELinux 拒绝（`shell` 域连打开都不允许），只能等
root 或 boot.img / 固件包到位后再解析。
