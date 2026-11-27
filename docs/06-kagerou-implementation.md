# Kagerou 实现剖析（源码级）

仓库：https://github.com/hsh114514/Kagerou — Sharp AQUOS R5G (908SH) 的纯内存临时 root。
本机源码已解包在 `kagerou-src/Kagerou-main/`（以下路径都相对该目录）。
配套阅读：`kagerou_analysis.md`（旧的可移植性对照，**第 6 节修正了其中三条结论**）。

一句话：**Shizuku 借 shell → 一个只跑一次的 futex-PI UAF（CVE-2026-43499）把
`selinux_state.enforcing`、`current->cred` 改成 root/permissive → `insmod` 一个被
ELF 改写过符号的 KernelSU-Next LKM（late-load）→ 用户态手工补上 init.rc 本该做的事。**

---

## 1. 漏洞与写原语（`poc/`）

### 1.1 缺陷

`do_select`/`___sys_sendmsg` 这类系统调用会把用户数据**原样拷到内核栈的局部数组**。
同一线程随后进 futex PI 路径时，`rt_mutex_waiter` 正好落在刚被写过的栈槽上；PI 链
回滚（`-EDEADLK`）路径释放了 waiter，但 `task->pi_blocked_on` 仍指向它 → 悬空指针，
而悬空指针所指的内容 = 我们灌进去的字节。再触发一次 PI 链，内核就按"我们的 waiter"
去 walk：`waiter->lock` 指向伪造的 `rt_mutex`，`lock->owner` 指向伪造的 `task`，于是
`rt_mutex_dequeue_pi()` 对伪造 `task->pi_waiters` 里的红黑树做 `rb_erase()`。

### 1.2 写原语：一次擦除 = 两次 8 字节指针写

`rb_erase` 走单子节点分支（`node->rb_left == NULL`）时执行两个 store
（`__rb_erase_augmented()`）：

```c
__rb_change_child(node, child, parent, root);   /* *(parent+8) = child  */
child->__rb_parent_color = pc;                  /* *(child)    = pc     */
```

设 `node->__rb_parent_color = pc`、`node->rb_right = v`、`node->rb_left = 0`：

| store | 目标 | 写入值 | 性质 |
|---|---|---|---|
| A | `*(pc+8)` | `v` | 主写，值必须是**可写的规范内核地址** |
| B | `*(v)` | `pc` | 附带写（会污染 `v` 处 8 字节） |

三种用法（`poc/src/core/util.c:519-571`、`poc/src/core/sendmsg_carrier.c:178-223`）：

* **zero-shape**：`rb_left = rb_right = 0` → 只有 A，写 `*(pc+8) = 0`，**纯 8 字节清零**，无附带写。
* **parent-shape**：`pc = target-8`、`v = value` → `*(target) = value`，附带写落在 `value` 上。
* **inverted/child-shape**：`rb_right = target`、`pc = value` → 主写变成 `*(value+8) = target`，
  真正的目标写是那"附带"的 `*(target) = value`。适合 `value` 不是可写地址的场合。

写值只能是**规范内核指针**（8 字节），所以能写 `cred`、能写"低字节为 0 的指针"（清
`enforcing`），不能直接写任意 8 字节常量。这正是代码里到处构造 `base+0x100` 这类
"低字节为 0 的可写地址"的原因（`poc/src/core/util.c:546-547`）。

### 1.3 两个载体

**A. pselect6 载体 + KernelSnitch（通用 GhostLock 路径）**

* `select(320, ...)` → `core_sys_select()` 在栈上分配 256 B 的 `stack_fds`
  （in/out/ex 各 5 word = 15 word 用户可控，后 15 word 内核清零），
  `PSELECT_SHIFT` 用来对齐 waiter 落在哪个 word（`fops.c:104-117`）。
* 需要一片**地址已知的受控内核页**放 fake lock / fake task / fake fops：
  `prepare_kernel_page()`（`util.c:681-898`）先用 KernelSnitch 泄漏 `mm_struct`
  地址（futex hash 碰撞计时），再 `mmap`-fault 掉目标 slab、用 AF_UNIX `sendmsg`
  的 **32 KB order-3 skb frag** 把 payload 灌回同一片物理页，`SKB_FRAG_BIAS=0xEC0`
  补偿 `unix_stream_sendmsg` 的 linear/frag 切分。
* 这条路的写目标是 `data_addr(x)` = **direct-map 别名**，因此需要
  `kernel_phys_load`（bootloader 决定，见 `target.h:12`、`offsets.h:8-14`）。

**B. sendmsg 载体 + perf（R5G 实际用的 "stack-only" 路径）**

`___sys_sendmsg` 的 `msg_name` 也是拷到栈上的 `sockaddr_storage`，且**逐字节可控**
（不像 `iovstack` 要过 `access_ok` 校验）。于是 `sendmsg_carrier.c:129-231` 直接把
fake lock / fake waiter 按**距栈顶 T 的固定偏移**摆进 `msg_name`，连受控页都不需要：

```
name[0x00] waiter->task / [0x08] waiter->lock      → 落在 T-0x168 起的 128 B
name[0x10] fake rt_mutex (waiters.root/leftmost/owner)
name[0x30] fake top waiter w0 (pi_tree={pc,v,0}, task, lock, prio)
```

T 由 `sample_kstack_T()` 用 `perf_event_open(PERF_SAMPLE_REGS_INTR)` 采 SP、取众数得到
（`kstack.c:19-133`，`KSTACK_T_OFFSET = 0x4000 - 0x190` 是 4.19 R5G 的 entry 栈帧常量）；
`current` 由同一份 perf 样本里的 **x22** 泄漏（`el0_svc_common` 入口 `mrs x22, SP_EL0`，
`kstack.c:140-249`）。

### 1.4 R5G 的实际执行序列

入口 `run_shell()`（`main.c:1419-1503`）/ `run_root_write()`（`main.c:1082-1174`），
每次写都 fork 一个子进程，子进程写完就 `pause()` 保活（`chain_in_child()`，`main.c:1320-1363`）。

1. `--fit`：perf 采样 syscall 路径 IP，按 **低 21 位 = `0x998e8`** 识别
   `el0_svc_common+0x48`，反解 KASLR slide（`main.c:1222-1287`）。
2. perf x22 泄漏本进程 `task_struct`（`main.c:1455`）。
3. 依次 mode 7 写 5 次（`main.c:1459-1488`）：
   `selinux_state = 0`（zero-shape，8 字节清零，`0x31b6000`）；`audit_enabled = 0`（`0x2a3ebf8`）；
   `panic_on_oops = 0`（`0x2a12c90`）；`task->cred = &init_cred`；`task->real_cred = &init_cred`。

   App 侧走的是同一入口的两种形状（`ShizukuLoader.java:217-229`）：
   `--stack-probe` + `STACK_CHILD_TARGET=1` + `STACK_TARGET_OFF=0x31b6001`
   （inverted shape，写值是栈地址 `T-0x170`，低字节 0 → 只清 `enforcing` 那一个字节），
   以及 `STACK_ZERO_WRITE=1` + `STACK_TARGET_OFF=0x27b9558`（`sig_enforce` 清零，
   好让 `insmod` 接受未签名模块）。
4. `setresgid/setresuid(0,0,0)` 后 `root_repl()`（或 `--root-write` 时直接 exec 脚本）。

**约束**：fake waiter 的存储是受害者线程的内核栈，而且已被链进它的
`pi_waiters`，所以该进程必须 `KEEPALIVE` 一直活着；同一个进程里做第二次链会因为
残留节点 panic。这就是 README 里"每个启动周期只能执行一次漏洞"的根因
（`main.c:1064-1073`、`1301-1319`）。

### 1.5 通用路径的后续（R5G 用不到，但代码完整）

`PI write(mode 4)` 把 `ashmem_misc.fops` 改指向受控页上的伪造 `file_operations`
（read_iter=configfs_read_iter / write_iter=configfs_bin_write_iter），
再用 `ASHMEM_SET_NAME` 把 `ashmem_area->name`（= `file->private_data`）伪装成
`struct configfs_buffer`，得到**任意内核读写**（`util.c:927-964`；
name 里有 0 字节时靠"先写 1 再逐步截断"的 `try_set_ashmem_name_blob` 还原，
`util.c:363-400`）。再往上叠：pipe physrw（伪造 `pipe_buffer` → 1 字节精度读写，
`pipe_physrw.c:516+`）→ UMH 注入（`system_unbound_wq` 塞 `work_struct`，
让内核以 uid 0 执行 `--umh`）或直接改 cred（`root.c:299+`）。

### 1.6 设备表

`offsets.h` 按 `uname -r` 精确匹配（`main.c:94-117`），R5G 条目在
`devices/aquos_r5g/offsets.h`：`kimage_text_base=0xffffff8008080000`、
`kernel_phys_load=0x80080000`、`selinux_state+1`、以及
`STRUCT_OFFSETS_4_19_R5G`（task_cred=0x7d8、pi_waiters=0x8b0、**waiter_compact=1**）。
`waiter_compact` 区分两种 `rt_mutex_waiter` 布局：4.19/5.x/6.1 的 80 B
（task@0x30 lock@0x38 prio@0x40 deadline@0x48）vs 6.6+ 的 72 B 紧凑版
（`target.h:91-99` vs `common.h` 的 `words_compact[]`）。

---

## 2. KernelSU-Next v3.4.0-legacy 的 4.19 移植（`kernel/`）

"三层降级"，见 `kernel/r5g-4.19.patch`。

### 2.1 源码级：4.19 上语义不成立的机制换等价物

| 上游机制 | 4.19 的现实 | 替换 |
|---|---|---|
| kprobe/kretprobe hook | 未编 kprobe 路径（`build_wsl.sh:9` 只给 `CONFIG_KSU_SYSCALL_TABLE_HOOK=y`） | patch `sys_call_table`，9 个 syscall（execve/execveat/faccessat/newfstatat/reboot/prctl/openat/readlinkat/write），`hook/syscall_table_hook.c:513-541` |
| `task_work_add(pid1)` 写 allowlist | 4.19 只 kick 目标 CPU，Android init 长期停在 `epoll_wait`，永不消费 | 改 `schedule_work()`（`patch:714-818`） |
| `security_add_hooks()` 注入 LSM | 函数在 `.init.text`（已释放）、`security_hook_heads` 是 `__ro_after_init` | `KSU_R5G_NO_LSM_HOOKS` 直接不注册（`lsm_hooks.c:147-159`） |
| `path_umount` | 只存在于被 Kbuild `sed` 改过的构建树，运行 kernel 里没有 | `-UKSU_HAS_PATH_UMOUNT` → `ksys_umount()`（`Kbuild:334-338`） |
| `phys_from_virt()` | 4.19 `pmd_bad()` 把 2 MB block 判成 bad → 每次 patch `-ENOENT` | `__pa_symbol()`（`patch_memory.c`） |
| `strscpy_pad` / `*_notrace` preempt | 5.0 才有 | 版本闸门改 5.0 + 宏映射（`compat/kernel_compat.h`） |

`ksu_patch_text()` 的写文本机制（`hook/patch_memory.c:174-254`）：**不翻 PTE**
（避开厂商 EL2 保护），而是 `__pa_symbol()` + `set_fixmap_offset(FIX_TEXT_POKE0, phy)`
+ `copy_to_kernel_nofault()` + `clear_fixmap()`；多核用 `stop_machine()` 让最后一个
CPU 落笔、其余自旋后 `isb()`；`__flush_dcache_area()`/`__flush_icache_range()` 刷 cache。

### 2.2 ELF 级：199 个 import 全部改成 `SHN_ABS`

模块有 **199 个 `SHN_UNDEF` 导入**，其中 **39 个在内核里根本没导出**
（`do_mount` `selinux_state` `init_mm` `__set_fixmap` `avtab_*` `kallsyms_lookup_name` …），
而 `CONFIG_MODULE_FORCE_LOAD=n`。

`patch_ko.py` / `ElfPatch.java` 做的事完全一样：把每个 UND 符号
`st_shndx` 改成 `SHN_ABS(0xFFF1)`、`st_value = kbase + offset`。
内核 `simplify_symbols()` 对 `SHN_ABS` "什么都不用做"，于是：

* 跳过 `__ksymtab` 导出表查找 → 未导出符号可用；
* 跳过 `check_version()` CRC 比对 → `CONFIG_MODVERSIONS=y` 也不再拦人
  （产物里 161 条 CRC 变死数据）；
* 重定位类型（`ADR_PREL_PG_HI21` + `*_ABS_LO12_NC`，**没有 CALL26**）保留，
  由 loader 用新 `st_value` 现算。

`st_value` 必须在**设备上**算，因为 KASLR：`kbase = 0xffffff8008080000 + slide`
（`ShizukuLoader.java:34,78-80`），偏移表来自 `kernel/ksu-syms.txt`
（128,696 行 `name offset`），只取模块真正 import 的 199 个生成 `ksu_syms.tsv`（4.4 KB）。

### 2.3 语义级：late-load 的坑全部甩给用户态

`core/init.c:132-136` 唯一判据：`ksu_late_loaded = (current->pid != 1)`——即"insmod 者不是 init"。
late 分支（`init.c:180-235`）**不做**：init.rc 注入（`post-fs-data`/`services`/`boot-completed`
三条 `exec u:r:ksu:s0 ... /data/adb/ksud`）、safe mode、`setresuid` hook、
`EVENT_POST_FS_DATA`/`EVENT_BOOT_COMPLETED`（`dispatch.c:116-146` 显式丢弃）、
`modules_update` 合并、`system/` overlay 挂载。

所以 `ksu_load.sh` 就是"人类版 boot 流程"：`mkdir -p /data/adb/ksu` →
`insmod kernelsu_r5g.ko allow_shell=1` → `echo 0 > enforce` →
`magiskpolicy --live` 注入 `ksu`/`ksu_file` 域 → `ksud install`（失败则 `cp`+`chmod 755`）
→ `chcon u:object_r:ksu_file:s0 /data/adb/ksud` → 恢复 `enforcing`。
`ksu_modules.sh` 补 `modules_update → modules` 的 mv，以及手动起 `zygiskd`/`lspd` 再
`kill -9 zygote64` 热重启（lspd 必须 `nsenter -t 1 -m` 进 init 的 mount ns）。

`KSU_R5G_HIDE_MODULE`（`init.c:255-267`）`list_del_rcu(&THIS_MODULE->list)`：
`/proc/modules` 看不到模块，代价是**不可卸载**。
`KSU_R5G_ENFORCE_IF_READY`：只有 `su` 域真进了 live policy 才 `setenforce 1`，否则留在 permissive。

---

## 3. App 层（`app/`）

* **借 shell**：Shizuku `IShizukuService.newProcess(String[] cmd, String[] env, String dir)`
  （v11+）由 Shizuku 服务进程直接 `execve`，**没有 shell、不做分词**，env 普遍是空数组
  → 代码里全是绝对路径（`ShizukuRunner.java:46-52`）。原因是 `perf_event_open` 只给
  `shell`/`runas_app`，`untrusted_app` 拿不到。
* **两级落地**：assets → `/data/data/<pkg>/files/bin` → 外部
  `/storage/emulated/0/Android/data/<pkg>/files/bin`（shell 读不到 `/data/data`）
  → shell 侧 `cp` 到 `/data/local/tmp/r5gk`，`chmod 751`；`.ko` 单独 `640`。**不处理 noexec**。
* **`targetSdk = 28` 是刻意的**：`untrusted_app_27` 保留 `exec` 和宽松 seccomp。
* **顺序**：`--fit` → `ElfPatch`（在设备上改 `.ko`）→ `--stack-probe`（写 `0x31b6001` 关 SELinux）
  → `--stack-probe`（`STACK_ZERO_WRITE` 写 `0x27b9558` 关 `sig_enforce`）→
  `--root-write ksu_load.sh` → `su -c id` 冒烟 → `getenforce` 必须回到 `Enforcing`。
* **零持久化**：没有 SharedPreferences；`BootPhase` 只有 IDLE/RUNNING/SUCCESS/FAILURE。
* 硬编码：`KBASE_BASE=0xffffff8008080000`、`PERMISSIVE_OFF=0x31b6001`、
  `SIGENFORCE_OFF=0x27b9558`、`/data/local/tmp/r5gk`、`com.rifsxd.ksunext`。

---

## 4. 数据流总览

```
Shizuku(shell) ──execve──▶ r5g.bin --fit            → slide（stdout 一行）
                           ElfPatch(kernelsu.ko)    → kernelsu_r5g.ko（199 个 SHN_ABS）
                           r5g.bin --stack-probe    → selinux permissive / sig_enforce=0
                           r5g.bin --root-write sh  → uid 0 子进程
                                                        │
                                          ksu_load.sh ──┼─ insmod kernelsu_r5g.ko
                                                        ├─ magiskpolicy --live
                                                        ├─ ksud install + chcon ksu_file
                                                        └─ echo 1 > enforce
                           ksu_modules.sh merge/lsposed（模块合并、zygiskd/lspd、热重启）
```

---

## 5. 每 boot 一次性 / 脆弱点清单

1. 漏洞每 boot 只能打一次（fake waiter 挂在活线程的内核栈上）。
2. `.ko` 与**这一版 vmlinux 的符号偏移**强绑定：vermagic 逐字匹配
   （`4.19.125-perf SMP preempt mod_unload modversions aarch64`）、`module_layout` CRC
   `0x814897c5`、`ksu_syms.tsv` 的 199 个偏移。
3. 模块摘链后不可卸载、`kernelsu_exit()` 不可达。
4. 多处"静默降级"：`rules` 注入抢不到 `write_trylock` 就跳过（1 s 超时）、
   `sys_call_table` 找不到就整体放弃 hook、`ksu_enforce.sh` 第二批规则失败被 `2>/dev/null` 吞掉。
5. `kbase` 只吸收 KASLR slide，不吸收编译差异 → 换内核树/换 config 必须重生成符号表。

---

## 5.5 SH-04L 载体几何实测（808SH/SH-04L Image，反汇编）

记法：`d = Σ(沿途各帧) − frame 内偏移`，即"距该线程内核栈顶 T 的字节数"；
入口帧 `0x110`（`el0_svc_naked` 的 `stp x0, x26, [sp, #0x110]`，4.14 的 S_FRAME_SIZE）。
两侧入口帧相同，所以入口帧在差值里自动抵消。

| 路径 | 帧 | 对象 | 帧内偏移 | d | 距 T |
|---|---|---|---|---|---|
| futex（`FUTEX_WAIT_REQUEUE_PI`，内联进 do_futex） | SyS_futex 0x70 + do_futex 0x1f0 | `rt_waiter` | `sub x2, x29, #0xc0`, x29=sp+0x190 → **0xd0** | **0x2a0** | T−0x2a0 |
| futex（`FUTEX_LOCK_PI`，独立函数） | SyS_futex 0x70 + futex_lock_pi 0x190 | `rt_waiter` | `add x2, sp, #0x80` → **0x80** | **0x290** | T−0x290 |
| `pselect6` | SyS_pselect6 0xa0 + core_sys_select 0x1c0 | `stack_fds` | `add x21, sp, #0x50`（`bits = stack_fds`） | **0x320** | T−0x320 |
| `select` | SyS_select 0x80 + core_sys_select 0x1c0 | `stack_fds` | 0x50 | **0x300** | T−0x300 |
| `sendmsg` | SyS_sendmsg 0x90 + ___sys_sendmsg 0x190 | `sockaddr_storage address` | `str x10,[x2]`, x10=x29−0x88=sp+**0xb8** | **0x278** | T−0x278 |
| `sendmsg` | 同上 | `iovstack` | `str x9,[sp,#8]`, x9=sp+**0x38** | **0x2f8** | T−0x2f8 |

### pselect 载体：结构性不可行

`core_sys_select`（`fs/select.c:630-642`）：

```c
	bits = stack_fds;                       /* add x21, sp, #0x50 */
	if (size > sizeof(stack_fds) / 6) { ... kvmalloc ... }
	fds.in = bits; fds.out = bits+size; fds.ex = bits+2*size; ...
```

`SELECT_STACK_ALLOC = 256` → `sizeof(stack_fds)/6 = 42`，而 `size = FDS_LONGS(nfds)*8`
只能是 8/16/24/32/40 → **用户可控的只有前 `3*size ≤ 120` 字节**，其余 `res_*` 被内核清零。
`nfds > 320` 会让 `size=48` 越过 42 的门槛，直接走 `kvmalloc`，缓冲区离开内核栈，载体失效。

而 waiter 落在 `stack_fds` 偏移 `0x320−0x2a0 = 0x80 = 128`，需要覆盖到 `0x80+0x50 = 0xd0 = 208`。
**128 > 120，且 208 永远够不着** → SH-04L 上 `pselect6`/`select` 载体无解（不是调参问题）。

### sendmsg 载体：可用，waiter 尾部刚好落在窗口里

窗口 `[T−0x278, T−0x1f8)`（128 B），waiter `[T−0x2a0, T−0x250)`。
交集 = `[T−0x278, T−0x250)` = waiter 偏移 `[0x28, 0x50)`，即
`pi_tree.rb_left / task / lock / prio / deadline`。

而 R5G 的 `msg_name` 载体真正需要的也只是这一段（`name[0x00]=task`、`name[0x08]=lock`）——
tree_entry 那一段本来就是垃圾（waiter 早已从 `lock->waiters` 摘除，只留 `pi_blocked_on` 悬空）。
所以 SH-04L 的映射是整体平移 **+0x28（5 个 word）**：

| 字段 | R5G（waiter 基址 = name[0]） | SH-04L（waiter 基址 = name[−0x28]） |
|---|---|---|
| `waiter->task` (0x30) | `name[0x00]` | `name[0x08]` |
| `waiter->lock` (0x38) | `name[0x08]` | `name[0x10]` |
| `waiter->prio` (0x40) | `name[0x10]` | `name[0x18]` |
| `waiter->deadline` (0x48) | `name[0x18]` | `name[0x20]` |
| 剩余可用空间 | `[0x20,0x80)` = 96 B | `[0x00,0x08)` + `[0x28,0x80)` = 96 B |

fake lock（`struct rt_mutex`，0x20 B）+ fake top-waiter w0（0x50 B）= 0x70 = 112 B > 96 B，
所以两者不能全塞进 `msg_name`。按地址可知性有两种放法（都靠 perf 测出 T）：

1. **w0 放 name `[0x28,0x78)`（0x50 B 正好），fake lock 放 `iovstack`**（T−0x2f8，128 B，
   内容来自我们把 8 个 iovec 的 `{base,len}` 原样写入）。
2. **w0 放 name `[0x28,0x78)`，fake lock 放 `ctl`**（T−0x320，36 B ≥ 0x20，来自 `msg_control` 的
   `copy_from_user(ctl_buf, ...)`，native 路径逐字节复制）。

两种都需要 sendmsg 在**解引用 iovec 之前就阻塞**（否则 `access_ok` 会把内核地址拒掉）；
unix stream 在 `sock_alloc_send_pskb` 阶段就等 sndbuf，满足这个条件。

---

## 6. 对 SH-04L（4.14.190）的三条修正
`kagerou_analysis.md` 里的结论建立在"通用 pselect + physrw 路径"上；**R5G 实际走的是
1.3-B 的 stack-only 路径**，门槛低得多：

| 旧结论 | 修正 |
|---|---|
| 必须拿到 `kernel_phys_load`（bootloader 决定，无法从 boot.img 推） | **不需要**。stack-only 路径写的是 canonical image 地址（`kaslr_base + off`），不碰 direct-map 别名 |
| 必须凑齐 28 个 kallsyms 符号 | **不需要**。漏洞侧只要 `init_task`、`init_cred`、`empty_zero_page`、`selinux_state`(+1)、`audit_enabled`、`panic_on_oops`；其余 20 多个是 physrw/UMH/CFI 路径专用 |
| 必须实测 `PSELECT_SHIFT` | **不适用**。R5G 用 `sendmsg` 的 `msg_name` 载体，不是 `pselect6` |

4.14 真正要重新测的是这 4 个量：

1. **KASLR slide 的锚点**：R5G 用 `el0_svc_common+0x48`（低 21 位 `0x998e8`）+
   `leak_current_x22` 的 x22 范围 `[kbase+0x198a0, kbase+0x19a00)`，都是 4.19 R5G 专属。
   4.14 的 arm64 入口是 `el0_svc`/`el0_svc_naked`，栈帧与寄存器约定都不同，要重新选锚
   （或改用"任意高频 syscall 路径 IP 众数"这种与符号无关的拟合）。
2. **`KSTACK_T_OFFSET`**：`0x4000 - 0x190` 由 `S_FRAME_SIZE` + el0 入口帧大小决定，
   4.14 是另一组常量。
3. **`msg_name` 在栈上的落点**：`T-0x158`(lock) / `T-0x138`(w0) / `T-0x170`(child)
   是 4.19 R5G 的 `___sys_sendmsg` 帧布局，4.14 要重推（同一函数，但帧大小与内联不同）。
4. **`rt_mutex_waiter` 布局**：4.14.190 有 `deadline`（80 B，task@0x30/lock@0x38/
   prio@0x40/deadline@0x48），与 R5G 的 `waiter_compact=1` 同构 → `prepare_pselect_fdsets`
   的 compact 词表可直接沿用。

另外两处要在 4.14 源码上核实（不是猜）：

* `__rb_erase_augmented()` 的单子节点分支是否同样是
  `__rb_change_child()` + `child->__rb_parent_color = pc` 两个 store
  （2.6.x 起结构没变，但要确认 `__rb_change_child` 在 4.14 是
  `WRITE_ONCE(parent->rb_left/rb_right, new)`）。
* `rt_mutex_adjust_prio_chain()` 的 `-EDEADLK` 回滚路径在 4.14 是否同样释放 waiter
  而留下 `pi_blocked_on`（CVE 影响区间写的是 2.6.39~7.1，应当成立，但要对着
  4.14.190 的 `kernel/locking/rt_mutex.c` 逐行确认）。

---

## 7. B 载体已落地（`ghostlock-sh04l-build/src/sendmsg_route.c`）

改动清单：

| 文件 | 改动 |
|---|---|
| `src/sendmsg_route.c` | 新增。`do_sendmsg_fake_lock_route()`：二次 sendmsg 载体 + 用户态自旋 + `try_cfi_stage()` 校验 + 页面重建重试 |
| `src/main.c` | `waiter_thread()` 里 `#if USE_SENDMSG_ROUTE` 分派到新载体，其余机型仍走 pselect |
| `src/common.h` | 原型声明 |
| `src/targets/sh04l/target.h` | `USE_SENDMSG_ROUTE 1`、`SENDMSG_NAME_BYTES 40`、`WAITER_LOCAL_OFF 0x80 → 0xd0` |
| `Makefile` / `port808sh/build.ps1` | 源文件列表加入 `sendmsg_route.c` |

载体两条 sendmsg 的写法（与 `slide.c` 的 oracle 同构）：

```
name[0x00..0x28) = { pi_tree.rb_left, task, lock, prio, deadline }   → address[] 侧
iov[5..7]        = { tree.rb_left, tree.rb_right, pi_tree.parent, pi_tree.rb_right } → iovstack 侧
iov[0..4]        = 0（无数据，sendmsg 不碰任何用户指针）
```

顺序是**先 name 后 iov**：`move_addr_to_kernel()` 失败（`audit_sockaddr` 拒绝伪 family）也不会
压掉 `import_iovec()` 的复制；两次复制在协议 send 之前完成。之后线程只在用户态自旋
（`__asm__ volatile("yield")`，**不能有任何系统调用**，否则复写的栈槽会被覆盖），
由 consumer 线程 `sched_setattr(waiter_tid)` 触发 PI 链。

关键点：`fake_lock` / `fake_w0` / `fake_fops` 仍在 SKB 载荷页里（`page_base + *_OFF`），
**不需要知道栈顶 T，也不需要 perf**——这是相比 Kagerou 原版最大的简化。

构建验证（zig 0.17，`aarch64-linux-musl -static`）：

```
ghostlock-sh04l   1,963,432 B   OK（-Wall -Wextra 无告警）
ghostlock-808sh    OK
ghostlock-aresin   失败：slide.c:202 用了 EMPTY_ZERO_PAGE，aresin/target.h 没定义（既有问题，与本次改动无关）
```

反汇编确认生成的代码顺序为
`socket → sendmsg(name) → sendmsg(iov) → 自旋（无调用）→ close → try_cfi_stage`。

设备侧观测点：

```
sendmsg route attempt=1 ret=.. fired=1 spins=.. calls=1 success=1
sendmsg route done calls=1 success=1 step=0
```

失败码：`60` 缺页基址、`61` socket 失败、`62` 链走完但 CFI 校验没通过、
`63` consumer 没触发、`64` 重试时页面准备失败、`65` `sched_setattr` 返回非 0。

---

## 8. 真机执行记录（SH-04L, 03.00.01 / 4.14.190-perf #5，adb shell uid 2000）

### 8.1 已确认的三件事

| 结论 | 证据 |
|---|---|
| **栈载体几何正确** | `GLIDE_SAFE_WAITER=1`（把被覆盖的 waiter prio 设成 121，使 PI 链提前返回）跑完整流程**不 panic**；同一流程关掉该开关就 panic。说明写确实落在真 waiter 槽上，且内核读到了我们的值 |
| **perf KASLR 拟合可用** | 344 个 kernel 样本、0 个 user 样本；最热 IP `...a83c94`（237/344）→ 反解出 `text+0x3c94` = `el0_svc+0x14`（开中断后的第一条指令），355/433 样本被同一个 slide 解释。两次 boot 得到不同 slide（`0x1d54a00000` / `0x0dc9200000`），KASLR 与拟合都正常 |
| **设备代码布局 == 808SH 镜像** | `el0_svc` 落在 `_text+0x3c80`，与 808SH kallsyms 完全一致，反汇编得出的帧尺寸可直接用 |

### 8.2 顺带修掉的三个移植 bug

1. `targets/sh04l/target.h` 的 `FAKE_WAITER_*` 用的是 **6.x 紧凑 waiter** 布局
   （pi_tree@0x28、task@0x50、lock@0x58），4.14 是 pi_tree@0x18、task@0x30、lock@0x38、
   prio@0x40、deadline@0x48 → 页内 fake w0 的字段全部错位。
2. `get_ashmem_misc_fops_addr()` 把 `+0x10` 加了两次（`ASHMEM_MISC_FOPS_OFF` 已经是
   `miscdevice+0x10`），写目标变成 `ashmem_misc+0x20`。
3. 新增 `perf_slide.c`：perf 直接拟合 KASLR，**绕开依赖 `kernel_phys_load` 猜测值的
   slide 预言机**；`p0_data_alias()` 在 slide 已知后改走 canonical 地址。

### 8.3 当前卡点

KernelSnitch 的 `mm_struct` 泄漏**极其不稳定**：需要重试 6～34 次才成功，每次都要
fork 上千个线程。观测到：

| 泄漏在第几次成功 | 结果 |
|---|---|
| 6 | 继续走到 route（`SENDMSG_NO_FIRE=1` 那轮），一切正常 |
| 6 | 继续走到 route，链触发后 panic（当时的两个 bug） |
| 10 / 10 / 34 | **进程在泄漏成功后立刻消失，内核没有 panic** |

也就是说：重试次数一多（≥10），进程会在 `prepare_kernel_page` 泄漏成功之后、
`run_main_route_threads()` 之前被杀掉（无 panic、无 core 可读，`logcat -b events` 也拿不到，
dmesg/pstore 对 shell 全是 denied）——最可能是重试风暴累积的资源（线程/memfd/内存）触发了
OOM kill。

两个可行的下一步：

* **A. 治标**：降低 `prepare_good_kernel_page` 的重试上限、修 context 清理，让泄漏在
  前几次成功（开机 30 s 内跑命中率明显更高）。
* **B. 治本**：**彻底不用 KernelSnitch**——perf 已经能测栈顶 T，把 fake lock / fake w0
  直接摆进 `msg_name`+`ctl`（Kagerou 的 R5G 就是这样做的，全栈内、零堆喷），
  页泄漏这条最不稳的链路整个消失。SH-04L 的窗口够放：fake lock(0x20) 放 `ctl`(T-0x320)，
  fake w0(0x50) 放 `name[0x28..0x78)`，waiter 的 task/lock 在 `name[0x08]/[0x10]`。



---

## 11. 设备实测栈几何（SP_PROBE：perf 采 SP 深度，零写入）

方法：让采样线程反复做同一个系统调用，`perf_event_open(PERF_SAMPLE_REGS_INTR)` 取每个样本的
`ip` 和 `sp`，按 `depth = (栈基址+0x4000) - sp` 做直方图。帧边界会在直方图上形成阶梯，
于是**不需要任何内核写入**就能读出这台设备自己的帧尺寸。

`SP_PROBE=futex`（FUTEX_WAKE_PRIVATE）：

| depth | 函数 | 相对上一档 |
|---|---|---|
| **0x140** | `el0_svc` 入口 | — |
| 0x1b0 | `SyS_futex` | +0x70 |
| 0x3a0 | `do_futex` | +0x1f0 |
| 0x450 | `futex_wake` 内部 | — |

`SP_PROBE=sendmsg`（AF_UNIX sendmsg，带 name/ctl/8 iovec）：

| depth | 函数 | 相对上一档 |
|---|---|---|
| **0x140** | `el0_svc` 入口 | — |
| **0x1d0** | `SyS_sendmsg` | +0x90 |
| **0x360** | `___sys_sendmsg` | +0x190 |

### 结论：函数帧与镜像一致，入口帧差 0x30

`SyS_futex +0x70`、`do_futex +0x1f0`、`SyS_sendmsg +0x90`、`___sys_sendmsg +0x190`
全部与 808SH 镜像反汇编**一致**；唯一差异是**入口帧 0x140（不是 0x110）**，
于是整条链比按镜像推算的深 0x30。

### SH-04L 正确常量（实测，覆盖旧值）

| 对象 | depth (T−sp) | 说明 |
|---|---|---|
| `rt_mutex_waiter` | **0x2d0** | do_futex 0x3a0 − 0xd0 |
| `sockaddr_storage address` | **0x2a8** | ___sys_sendmsg 0x360 − 0xb8 |
| `ctl[]`（msg_control ≤36B） | **0x350** | 0x360 − 0x10 |
| `iovstack[8]` | **0x328** | 0x360 − 0x38 |

不变的关系：`waiter = address + 0x28`，`iovstack` 覆盖 `waiter[0x00,0x28)`。
所以 A 载体里 `name[]`/`iov[]` 的**相对偏移不用改**；需要改的是任何"从 T 直接算绝对地址"
的地方（B 的 `SW_ADDR_OFF/SW_CTL_OFF/SW_W0_OFF` 已按上表改成 0x2a8/0x350/0x280）。

### 操作教训

每次"链走失败"的实验都会留下**卡在内核里自旋的线程**（consumer 停在 `sched_setattr`），
它会持续占用 CPU 并把后续所有实验的读数污染掉（表现为下一次连 perf 拟合都过不去、
进程莫名消失）。**每次失败实验后必须先 `adb reboot` 再测**，否则数据不可信。

---

## 12. 二分链路的结论（含反汇编证据）与当前站位

### 12.1 已由实验证实的

| 事实 | 证据 |
|---|---|
| **悬空 waiter 在 `T-0x2d0`** | 第 0 档（`SW_SAFE`，`name[0x18]` 写 `120+nice`）让 `rt_mutex_waiter_equal()` 成立、链在 `[3]` 返回，`sched ret=0`。`prio` 位于 waiter+0x40 = `T-0x290` = `name[0x18]`，说明写确实被当作该 waiter 的 prio 读到了 |
| 入口路径（`sched_setattr` → `rt_mutex_adjust_prio_chain` → 返回）完全正常 | 同上，整轮 2 秒内完成、设备零损伤 |
| 链跑在 `preempt_disable()` 下 | `__sched_setscheduler` 里 `task_rq_unlock()` → `rt_mutex_adjust_prio_chain()`（preempt 已关）→ `balance_callback` |

### 12.2 反汇编 `rt_mutex_adjust_prio_chain`（808SH 镜像，布局与本机一致）

```
0x23c  bl _raw_spin_trylock        ; [5] lock->wait_lock
0x240  cbz w0, 0x60                ; 失败 → 回到 retry 序言（会永久自旋）
0x2a0  cmp x8, #1 ; b.ls 0x7e4     ; lock->owner <= 1  → 0x7e4
0x2e4  ldr x27,[x24,#0x10]         ; lock->waiters.rb_leftmost
0x2e8  ldr x8,[x27,#0x38]          ; leftmost->lock   ← leftmost=0 时空指针
0x2f0  b.ne 0x7f4 (brk #0x800)     ; BUG() 检查
0x7e4  unlock_irq ; mov w20,#0 ; b 0x7a0   ; owner==0 直接返回，**没有 wake_up_process**
```

两个由此推翻的旧假设：

1. **"`wake_up_process(init_task)` 是杀手"** —— 该分支不在 `owner==0` 路径里；
2. **L1（空树）是有效最小档** —— 空树会让 `0x2e8` 解引用 NULL（VMAP 栈下地址 0x38），
   必然挂/崩，与链路正确性无关。

### 12.3 试过且失败的档位

| 档 | 配置 | 结果 |
|---|---|---|
| 0 | `SW_SAFE=1`（prio 相等 → `[3]` 返回） | ✅ `sched ret=0`，设备无损 |
| 1 | `owner=0`、空树 | ❌ 挂（0x2e8 空指针，本就不该试） |
| 1b | `owner=0`、`waiter->lock` = 全零 iovstack | ❌ 挂 |
| 2 | `owner=0`、`waiters.root/leftmost = w0` | ❌ 挂 |
| 2b | 去掉载体前多余的 `FUTEX_UNLOCK_PI`（对齐 Kagerou 顺序） | ❌ 挂 |
| 2c | 双重覆盖两个候选 waiter 布局（0x2d0 与 0x2c0） | ❌ 挂 |
| 2d | victim 阻塞在 sendmsg 里（`SW_BLOCKING=1`，TASK_INTERRUPTIBLE 而非用户态自旋） | ❌ 挂 |

### 12.4 站位

**`[3]` 之前一切正常；一旦进入 `[4]`–`[9]`（读 `waiter->lock`、trylock、dequeue/enqueue）就自旋。**
自旋发生在 `preempt_disable()` + 可能持有 `task->pi_lock` 的上下文里，所以：
CPU 卡死 → RCU expedited 卡住 → 主线程 `D` 状态 → 设备 load 持续上涨直到看门狗重启。

**排除的**：栈几何（实测）、waiter 位置（第 0 档证明）、受控页（B 不用页）、
`kernel_phys_load`（canonical 同）、字段布局（源码核对）、`ctl` 是否写入（改用 iovstack 同样挂）、
wake 目标、victim 线程状态（自旋 vs 阻塞）、Kagerou 顺序、双 waiter 布局。

### 12.5 为什么必须换路线

剩下的可能性都只能靠"看崩溃/自旋栈"来区分，而这台设备的 shell 对
`dmesg`/`pstore`/`kallsyms`/`timer_list` 全 denied；进程内 perf 采样又被自旋本身造成的
RCU stall 堵死（`perf_event_open` 需要 RCU）。

**建议：先拿到任意一种可读内核日志的通道**（临时降级固件用已知漏洞、或别的调试口），
之后的定位是"看一眼栈 → 改一行"的量级。
