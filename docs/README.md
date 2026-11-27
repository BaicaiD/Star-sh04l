# docs —— 文档索引

数据可信度分三级，读之前先看这一栏：

| 级别 | 含义 |
|---|---|
| **A** | 有实测/反汇编/DWARF 证据，可当事实引用 |
| **B** | 由 A 推导得出，尚未直接测到 |
| **C** | 曾被写进结论、后来被推翻 → 见 [勘误](#勘误) |

---

## 文件

| 文件 | 内容 | 级别 |
|---|---|---|
| [01-verified-data.md](01-verified-data.md) | **已验证数据总表**：环境、符号、偏移、栈几何、载体、链控制流、已排除假设、勘误 | A |
| [02-progress-summary.md](02-progress-summary.md) | 进度总结：L1/L2/L3 三档定义、卡点、工具缺陷、操作备忘 | A |
| [03-pselect-cannot-reach-waiter.md](03-pselect-cannot-reach-waiter.md) | **pselect 载体为何结构性够不到 waiter**（含完整帧运算与实验反证） | A |
| [04-kernel-build-notes.md](04-kernel-build-notes.md) | 用 Sharp OSS 源码编内核：6 处必要改动、工具链取舍、距可刷 boot.img 的差距 | A |
| [05-kagerou-analysis.md](05-kagerou-analysis.md) | 上游 Kagerou 的实现思路分析 | B |
| [06-kagerou-implementation.md](06-kagerou-implementation.md) | 上游实现细节长文（原始设计文档） | B |
| [07-offsets.md](07-offsets.md) | 设备符号偏移清单 | A |
| [08-task_struct_offsets.h](08-task_struct_offsets.h) | 同上的头文件形式 | A |

---

## 勘误

> 这一节记录**曾经写进文档、后来被实验或反汇编推翻**的结论。
> 交叉引用时以本表为准，不要引用左侧的旧说法。

| # | 旧说法（出现在哪） | 实际 | 依据 |
|---|---|---|---|
| 1 | `pselect6: stack_fds = T-0x350`（01 第 4 节、02 第 2.5 节） | **`stack_fds = T-0x190`**，`fds.ex` 在 `T-0x140`；`T-0x350` 是 `sendmsg` 的 `ctl` 落点，被误抄到了 pselect 这一行 | 设备内核反汇编 `sys_pselect6`（帧 `0xa0`）+ `core_sys_select`（`add x21,sp,#0x50`）+ `fs/select.c:610` |
| 2 | "A 树只差参数没调对" | A 树**结构性不可行**：waiter 比 `core_sys_select` 整个帧更深，差 `0x160`，调 `n` 无法弥补 | 同上 + `GL_LOCKBAD=1` 实验反证（见 03） |
| 3 | "崩在内核里" | 是**活锁**：约 25–35 s 后看门狗 panic 重启，不是立刻 oops | 三次独立运行的重启延迟一致 |
| 4 | "`SyS_sendmsg` 经 `__sys_sendmsg` 中转，常量偏 0x90" | 直接调 `___sys_sendmsg`，原始常量正确 | 设备反汇编 |
| 5 | "`sendmsg` 载体够不着 `T-0x298`" | 精确覆盖，`name[0x10]` 就是 `waiter->lock` | `x24 == fl` 三组实测 |
| 6 | "`nanosleep` park 更安全" | 恰恰相反，它是毁掉 payload 的元凶；必须 `SW_SPIN=1` 用户态空转 | 对照实验 |
| 7 | "compat 分支能覆盖 waiter" | 差 `0xd0`，完全不重叠 | 反汇编 |
| 8 | "`x27` 在设备版是 `waiter->lock`" | 设备版 `x27 = arg4 = NULL`；`waiter->lock` 在 `x25+0x38` | 反汇编 |
| 9 | "`wait_lock` 上锁后第一次 trylock 应失败" | 实测仍走第二次失败那条路径，锁初值不影响 | `SW_LOCK_LOCKED=1` 对照 |

---

## 阅读顺序建议

1. [01-verified-data.md](01-verified-data.md) —— 先拿到全部硬数据
2. [03-pselect-cannot-reach-waiter.md](03-pselect-cannot-reach-waiter.md) —— 再看当前最重要的结论
3. [04-kernel-build-notes.md](04-kernel-build-notes.md) —— 想复现内核/符号表时看
4. [02-progress-summary.md](02-progress-summary.md) —— 想了解 L1/L2/L3 与踩过的坑时看
5. [05](05-kagerou-analysis.md) / [06](06-kagerou-implementation.md) —— 想改利用链本身时看
