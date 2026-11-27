#!/bin/bash
# Experiment 1: boot the lab kernel under gdb, break when the PI chain is
# entered from sched_setattr(), and dump the live waiter/lock state.
#
#   ./exp1.sh
set -u

LAB=${LAB:-$HOME/kbuild/lab}
Q=${Q:-$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64}
G=${G:-$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch}
VMLINUX=${VMLINUX:-$HOME/kbuild/qemu-out/vmlinux}
GDBSCRIPT=${GDBSCRIPT:-/mnt/google/Sharp/SH-04L_030000/android/qemu-lab/gdb-01-chain.gdb}
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH:-$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu}

[ -f "$LAB/Image" ] || { echo "missing $LAB/Image"; exit 1; }
[ -f "$VMLINUX" ]   || { echo "missing $VMLINUX"; exit 1; }

pkill -f qemu-system-aarch64 2>/dev/null
sleep 1

QD=${QD:-$HOME/kbuild/tools/qemu/usr/share/qemu}

echo "=== booting qemu (frozen, -S) ==="
"$Q" -M virt -cpu cortex-a72 -smp 2 -m 1024 \
     -L "$QD" -net none \
     -kernel "$LAB/Image" -initrd "$LAB/initramfs.cpio.gz" \
     -append "console=ttyAMA0 nokaslr" \
     -nographic -s -S > /tmp/qemu-lab.log 2>&1 &
QPID=$!
sleep 2

echo "=== gdb ==="
timeout 240 "$G" -batch -nx -q "$VMLINUX" -x "$GDBSCRIPT" 2>&1 | tail -90
RC=$?

echo
echo "=== qemu serial log ==="
tail -30 /tmp/qemu-lab.log

kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "exp1 done rc=$RC"
