# device —— 在手机上执行的脚本

所有脚本都跑在 **AQUOS R3 SH-04L / Android 11 / shell (uid 2000)** 上，
除 `device_probe.sh` 标了"需 root"以外，其余都不需要 root。

---

## 文件

| 文件 | 用途 | 需要 root |
|---|---|---|
| `device_probe.sh` | 现场信息采集：`uname`/`cmdline`/`/proc/config.gz`/关键符号/kallsyms 可见性，输出到 `/data/local/tmp/kprobe/` | 是（模板，供将来拿到 root 后用） |
| `poll.sh` | 轮询设备状态（uptime/load/进程数），用于判断"崩了还是活着" | 否 |
| `threads.sh` | 统计线程数（KernelSnitch 每轮会泄漏线程，需监控总量） | 否 |

> 偏移模板 `ghostlock_fill.txt` 没有入库：它是 GBK 编码的，且内容与
> [`../docs/07-offsets.md`](../docs/07-offsets.md) / [`../docs/08-task_struct_offsets.h`](../docs/08-task_struct_offsets.h) 重复。

---

## 设备事实（实测）

| 项 | 值 |
|---|---|
| 型号 | AQUOS R3 SH-04L，SM8150 (Kars) |
| 内核 | `4.14.190-perf #5 SMP PREEMPT` |
| Android | 11，build `03.00.01` |
| SELinux | **Enforcing**（全程未变） |
| 进程 | uid 2000 (shell)，Seccomp 0，`perf_event_paranoid=-1` |

### 能读 / 不能读

| 路径 | 结果 |
|---|---|
| `dmesg` | ❌ 拒绝（`dmesg_restrict`） |
| `/sys/fs/pstore/` | ❌ 拒绝（0700 root） |
| `/proc/kallsyms` | ❌ 全 0（`kptr_restrict`） |
| `/proc/last_kmsg` | ❌ 不存在 |
| `/dev/kmsg` | ❌ `crw--w---- root system` |
| `logcat -b kernel` | ❌ 空 |
| `/proc/sysrq-trigger` | ❌ 拒绝 |
| `logcat -b events` | ✅ 可用（`am_crash` / `am_proc_died` 等） |
| `/proc/uptime` `/proc/loadavg` | ✅ 可用 |

**这直接决定了调试方法**：拿不到内核日志、拿不到 panic 回溯，
所以判据只能是**重启延迟**——`<2 s` = 立刻 panic（真的走到了），
`~25–35 s` = 软锁死看门狗（没走到 / 卡在别处）。

---

## 常用命令

```bash
# 状态
adb shell 'uptime; cat /proc/loadavg'

# 位图对不上的时候确认设备到底在不在
adb devices | grep -w device

# 事件日志（找崩溃/被杀）
adb logcat -d -b events | grep -e am_crash -e am_kill -e am_proc_died

# 采集（需 root，暂不可用）
adb push device_probe.sh /data/local/tmp/
adb shell su -c 'sh /data/local/tmp/device_probe.sh'
adb pull /data/local/tmp/kprobe
```

---

## adb 上的两个坑

1. **每次调用都会打印** `* daemon not running; starting now at tcp:5037` / `* daemon started successfully`。
   在 PowerShell 里这会触发 `NativeCommandError`，必须过滤掉，否则日志里全是噪声。
2. **崩溃后 adb 会掉线**。A 树目前是自动重启回来（约 20–40 s），
   轮询就行，不用长按电源键；B 树时期遇到过需要长按 12–15 s 的情况。
