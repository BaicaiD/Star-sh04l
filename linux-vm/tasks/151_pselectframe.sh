#!/bin/sh
# 求 sys_pselect6 的函数栈帧，从而得出 core_sys_select 里 stack_fds 相对
# 系统调用进入时 sp（记作 T）的偏移；与 futex waiter 的 T-0x2d0 对齐比较。
set -u
GDB=$HOME/kbuild/tools/gdbm/usr/bin/gdb-multiarch
VML=$HOME/kbuild/boot/kernel.elf

echo "===== sys_pselect6 addr ====="
$GDB -batch -q -ex "file $VML" -ex "info address sys_pselect6" 2>&1 | grep -v '^$'
echo "===== sys_pselect6 head ====="
$GDB -batch -q -ex "file $VML" -ex "disassemble sys_pselect6" 2>&1 | sed -n '1,45p'

echo "===== do_futex head ====="
$GDB -batch -q -ex "file $VML" -ex "disassemble do_futex" 2>&1 | sed -n '1,30p'

echo "===== sys_futex head ====="
$GDB -batch -q -ex "file $VML" -ex "info address sys_futex" 2>&1 | grep -v '^$'
$GDB -batch -q -ex "file $VML" -ex "disassemble sys_futex" 2>&1 | sed -n '1,30p'

echo "===== el0_svc ==="
$GDB -batch -q -ex "file $VML" -ex "disassemble el0_svc" 2>&1 | sed -n '1,25p'
