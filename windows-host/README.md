# windows-host —— Windows 侧的编排

Windows 侧不跑任何内核/设备逻辑，只做两件事：**把脚本送到 Linux 构建机**、**交叉编译 exploit**。

---

## 1. `remote.ps1` / `ssh-remote.ps1` —— 把本地脚本喂给远端 bash

在这台机器上吃过的最大亏是 **Windows → ssh → bash 的引号三层转义**。
解法是彻底绕开转义：本地脚本 **base64**，通过 stdin 管道喂给远端 `base64 -d | bash -s`。

```powershell
# 跑一个 tasks/ 下的脚本
powershell -NoProfile -ExecutionPolicy Bypass -File .\remote.ps1 .\tasks\150_selectframe.sh

# 换端口 / 换目标
powershell -NoProfile -ExecutionPolicy Bypass -File .\remote.ps1 -Port 2222 .\tasks\foo.sh

# 给脚本传参（会变成 -- 'a' 'b' 追加在 bash -s 之后）
powershell -NoProfile -ExecutionPolicy Bypass -File .\remote.ps1 .\tasks\foo.sh one two
```

关键点：

| 项 | 说明 |
|---|---|
| 认证 | `-i $root/.dsh-ssh/sh04l_kbuild_key`，`IdentitiesOnly=yes`、`BatchMode=yes` |
| `known_hosts` | 放在 `.dsh-ssh/known_hosts`，不污染用户 profile |
| 目标地址 | `-Target` 缺省时读 `.dsh-ssh/target.txt` 的第一行非注释行 |
| 大小上限 | base64 后 60000 字符（一次性传输的硬限制） |
| `ssh-remote.ps1` | 同上，是早期变体，保留作兼容 |

> `.dsh-ssh/` 里有**私钥**，已进 `.gitignore`，**绝对不要提交**。
> 换机器时自己生成一对，把公钥写到构建机的 `~/.ssh/authorized_keys`。

---

## 2. `build.ps1` —— 交叉编译 exploit

用 [zig](https://ziglang.org/) 当交叉 C 编译器，一条命令产出静态 aarch64-linux-musl 可执行文件
（`-static` + bionic 无依赖，直接 `adb push` 就能跑）。

```powershell
# A 树（pselect 载体）
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1

# B 树（sendmsg 载体 + stackwrite.c）
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -Tree b-tree -Target sh04l

# A 树 + 顺带编 preload.so（best-effort）
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -Preload

# 指定 zig 路径
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -Zig C:\zig\zig.exe
```

zig 查找顺序：`-Zig` → `$env:ZIG` → `PATH` 里的 `zig` → 仓库上一级的 `.tools/zig/ziglang/zig.exe`（开发时的布局）。

产物：

| 树 | 产物 | 说明 |
|---|---|---|
| `a-tree` | `out/ghostlock-<target>` | pselect 载体 + 页内 fake_lock/waiter/fops |
| `b-tree` | `out/ghostlockB-<target>` | sendmsg 载体 + 栈内假锁（L1/L2/L3） |

编译参数（和上游 Kagerou 的 poc 一致）：

```
-target aarch64-linux-musl -static -O2 -fPIE -pthread
-I <tree>/src -include <tree>/src/targets/<target>/target.h
```

`buildB.ps1` 只是 `build.ps1 -Tree b-tree` 的兼容入口。

> Linux 上编译用 [`../exploit/build.sh`](../exploit/build.sh)。

---

## 3. 一次完整的实验流程

```powershell
# 1) 编 A 树
cd windows-host
powershell -File .\build.ps1

# 2) 推到手机
$adb = 'C:\Tools\platform-tools-latest-windows\platform-tools\adb.exe'
& $adb -s <serial> push .\out\ghostlock-808sh /data/local/tmp/glA
& $adb -s <serial> shell 'chmod 755 /data/local/tmp/glA'

# 3) 基线（链不执行，应当干净跑完）
& $adb -s <serial> shell 'cd /data/local/tmp && SKIP_CHAIN=1 ./glA 2>&1'

# 4) 真跑（可能触发看门狗重启）
& $adb -s <serial> shell 'cd /data/local/tmp && ./glA 2>&1'
```

### adb 使用注意

- 每次调用都会打印 `daemon not running; starting now at tcp:5037` 噪声，**注意过滤**，
  否则会把 PowerShell 的 `NativeCommandError` 混进日志
- 设备崩溃后 adb 会掉线；本机能自动重启回来（约 20–40 s），**不用长按电源键**。
  B 树时期曾需要长按 12–15 s，A 树目前都是自动恢复
- 读大文件用 `dd if=... bs=512 skip=N count=1` 分段读，比 `cat` 稳
