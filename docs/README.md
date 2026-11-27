<div align="center">

# 📚 docs

**已验证数据 · 推导 · 勘误**

![files](https://img.shields.io/badge/files-8-1A73E8)
![updated](https://img.shields.io/badge/updated-2026--11--28-0F9D58)
![errata](https://img.shields.io/badge/errata-9-EA4335)

</div>

---

## 🎚 数据可信度

读任何一张表之前先看它的级别：

| 级别 | 标记 | 含义 |
|:--:|:--:|:--|
| **A** | 🟢 | 有实测 / 反汇编 / DWARF 证据，**可当事实引用** |
| **B** | 🟡 | 由 A 推导得出，尚未直接测到 |
| **C** | 🔴 | 曾被写进结论、后来被推翻 → 见 [勘误](#-勘误) |

---

## 🗂 文件索引

| 文件 | 内容 | 级别 |
|:--|:--|:--:|
| [01-verified-data.md](01-verified-data.md) | ⭐ **已验证数据总表**：环境、符号、偏移、栈几何、载体、链控制流、已排除假设 | 🟢 |
| [02-progress-summary.md](02-progress-summary.md) | 进度总结：L1/L2/L3 三档定义、卡点、工具缺陷、操作备忘 | 🟢 |
| [03-pselect-cannot-reach-waiter.md](03-pselect-cannot-reach-waiter.md) | ⭐ **pselect 载体为何结构性够不到 waiter**（完整帧运算 + 实验反证） | 🟢 |
| [04-kernel-build-notes.md](04-kernel-build-notes.md) | 用 Sharp OSS 源码编内核：6 处必要改动、工具链取舍、距可刷 boot.img 的差距 | 🟢 |
| [05-kagerou-analysis.md](05-kagerou-analysis.md) | 上游 Kagerou 的实现思路分析 | 🟡 |
| [06-kagerou-implementation.md](06-kagerou-implementation.md) | 上游实现细节长文（原始设计文档） | 🟡 |
| [07-offsets.md](07-offsets.md) | 设备符号偏移清单 | 🟢 |
| [08-task_struct_offsets.h](08-task_struct_offsets.h) | 同上的头文件形式 | 🟢 |

---

## ⚠️ 勘误

> [!WARNING]
> 这一节记录**曾经写进文档、后来被实验或反汇编推翻**的结论。
> 交叉引用时**以本表为准**，不要引用「旧说法」那一列。

| # | 影响 | 旧说法（出现在哪） | 实际 | 依据 |
|:--:|:--:|:--|:--|:--|
| 1 | 🔴 高 | `pselect6: stack_fds = T-0x350`（01 §4、02 §2.5） | **`stack_fds = T-0x190`**，`fds.ex` 在 `T-0x140`；`T-0x350` 是 `sendmsg` 的 `ctl` 落点，被误抄到了 pselect 这一行 | 设备内核反汇编 `sys_pselect6`（帧 `0xa0`）+ `core_sys_select`（`add x21,sp,#0x50`）+ `fs/select.c:610` |
| 2 | 🔴 高 | 「A 树只差参数没调对」 | A 树**结构性不可行**：waiter 比 `core_sys_select` 整个帧更深，差 `0x160`，调 `n` 无法弥补 | 同上 + `GL_LOCKBAD=1` 实验反证（见 03） |
| 3 | 🔴 高 | 「崩在内核里」 | 是**活锁**：约 25–35 s 后看门狗 panic 重启，不是立刻 oops | 三次独立运行的重启延迟一致 |
| 4 | 🟡 中 | 「`SyS_sendmsg` 经 `__sys_sendmsg` 中转，常量偏 `0x90`」 | 直接调 `___sys_sendmsg`，原始常量正确 | 设备反汇编 |
| 5 | 🟡 中 | 「`sendmsg` 载体够不着 `T-0x298`」 | 精确覆盖，`name[0x10]` 就是 `waiter->lock` | `x24 == fl` 三组实测 |
| 6 | 🟡 中 | 「`nanosleep` park 更安全」 | 恰恰相反，它是毁掉 payload 的元凶；必须 `SW_SPIN=1` 用户态空转 | 对照实验 |
| 7 | 🟢 低 | 「compat 分支能覆盖 waiter」 | 差 `0xd0`，完全不重叠 | 反汇编 |
| 8 | 🟢 低 | 「`x27` 在设备版是 `waiter->lock`」 | 设备版 `x27 = arg4 = NULL`；`waiter->lock` 在 `x25+0x38` | 反汇编 |
| 9 | 🟢 低 | 「`wait_lock` 上锁后第一次 trylock 应失败」 | 实测仍走第二次失败那条路径，锁初值不影响 | `SW_LOCK_LOCKED=1` 对照 |

---

## 🧭 阅读顺序

```mermaid
flowchart LR
    A["01 已验证数据<br/>先拿硬数据"] --> B["03 pselect 结论<br/>当前最重要"]
    B --> C["04 内核编译<br/>想复现时看"]
    C --> D["02 进度与坑"]
    D --> E["05 / 06 上游实现<br/>想改利用链时看"]
    style A fill:#1A73E8,color:#fff
    style B fill:#EA4335,color:#fff
```

<details>
<summary><b>文字版</b></summary>

1. [01-verified-data.md](01-verified-data.md) —— 先拿到全部硬数据
2. [03-pselect-cannot-reach-waiter.md](03-pselect-cannot-reach-waiter.md) —— 再看当前最重要的结论
3. [04-kernel-build-notes.md](04-kernel-build-notes.md) —— 想复现内核 / 符号表时看
4. [02-progress-summary.md](02-progress-summary.md) —— 想了解 L1/L2/L3 与踩过的坑时看
5. [05](05-kagerou-analysis.md) / [06](06-kagerou-implementation.md) —— 想改利用链本身时看

</details>
