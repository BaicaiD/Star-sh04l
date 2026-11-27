#!/bin/bash
# Experiment 4: replicate the exact level-2 / level-3 fake state from
# ghostlock-sh04l-buildB/src/stackwrite.c inside QEMU and observe where the
# PI chain actually goes.
#
#   ./exp4.sh 2    # owner = 0        (should return cleanly)
#   ./exp4.sh 3    # owner = init|1   (should reach the requeue / rb_erase)
set -u

MODE=${1:?usage: exp4.sh <2|3>}
LAB=${LAB:-$HOME/kbuild/lab}
Q=${Q:-$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64}
G=${G:-$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch}
VMLINUX=${VMLINUX:-$HOME/kbuild/qemu-out/vmlinux}
QD=${QD:-$HOME/kbuild/tools/qemu/usr/share/qemu}
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH:-$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu}

pkill -f qemu-system-aarch64 2>/dev/null
sleep 1
rm -f /tmp/qemu-lab.log

"$Q" -M virt -cpu cortex-a72 -smp 2 -m 1024 \
     -L "$QD" -net none \
     -kernel "$LAB/Image" -initrd "$LAB/initramfs.cpio.gz" \
     -append "console=ttyAMA0 nokaslr probe" \
     -nographic -s -S > /tmp/qemu-lab.log 2>&1 &
QPID=$!
sleep 2

timeout 240 "$G" -batch -nx -q "$VMLINUX" \
    -ex "set \$mode = $MODE" \
    -x /mnt/google/Sharp/SH-04L_030000/android/qemu-lab/gdb-04-l2l3.gdb 2>&1 \
    | sed -n '/replicating level/,$p' | head -60

kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
