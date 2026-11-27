#!/bin/sh
# 静态核对 pselect 的 stack_fds 帧偏移 vs futex waiter 的帧偏移。
# 目的：确认 prepare_pselect_fdsets() 里那 5 个 ex 字到底落在
# 核栈的哪个位置，跟 target.h 假设的"waiter->task = T-0x2a0"是否一致。
set -u
GDB=$HOME/kbuild/tools/gdbm/usr/bin/gdb-multiarch
VML=$HOME/kbuild/boot/kernel.elf
[ -x "$GDB" ] || { echo "no gdb: $GDB"; exit 1; }
[ -f "$VML" ] || { echo "no vmlinux: $VML"; exit 1; }

echo "===== symbols ====="
$GDB -batch -q -ex "file $VML" \
  -ex "info address core_sys_select" \
  -ex "info address do_select" \
  -ex "info address futex_wait_requeue_pi" \
  -ex "info address do_futex" \
  -ex "info address rt_mutex_adjust_prio_chain" 2>&1 | grep -v '^$'

echo "===== core_sys_select ====="
$GDB -batch -q -ex "file $VML" -ex "disassemble core_sys_select" 2>&1 | sed -n '1,90p'

echo "===== sys_pselect6 / pselect6 ====="
$GDB -batch -q -ex "file $VML" -ex "disassemble SYSCALL_DEFINE6(pselect6" 2>&1 | sed -n '1,50p'
