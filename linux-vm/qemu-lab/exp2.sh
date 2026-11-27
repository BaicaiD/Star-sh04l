#!/bin/bash
# Experiment 2 (A/B): does a locked wait_lock on the fake rt_mutex turn the
# chain into the infinite "retry" loop?
#
#   ./exp2.sh control   -> boot straight through, sched_setattr must return 0
#   ./exp2.sh locked    -> gdb forces wait_lock to "locked" at chain entry
set -u

MODE=${1:-locked}
LAB=${LAB:-$HOME/kbuild/lab}
Q=${Q:-$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64}
G=${G:-$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch}
VMLINUX=${VMLINUX:-$HOME/kbuild/qemu-out/vmlinux}
QD=${QD:-$HOME/kbuild/tools/qemu/usr/share/qemu}
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH:-$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu}

pkill -f qemu-system-aarch64 2>/dev/null
sleep 1
rm -f /tmp/qemu-lab.log

if [ "$MODE" = control ]; then
    echo "=== CONTROL: plain boot, no gdb ==="
    timeout 90 "$Q" -M virt -cpu cortex-a72 -smp 2 -m 1024 \
        -L "$QD" -net none \
        -kernel "$LAB/Image" -initrd "$LAB/initramfs.cpio.gz" \
        -append "console=ttyAMA0 nokaslr" \
        -nographic > /tmp/qemu-lab.log 2>&1
    echo "--- serial tail ---"
    tail -15 /tmp/qemu-lab.log
    exit 0
fi

echo "=== TEST: locked wait_lock ==="
"$Q" -M virt -cpu cortex-a72 -smp 2 -m 1024 \
     -L "$QD" -net none \
     -kernel "$LAB/Image" -initrd "$LAB/initramfs.cpio.gz" \
     -append "console=ttyAMA0 nokaslr" \
     -nographic -s -S > /tmp/qemu-lab.log 2>&1 &
QPID=$!
sleep 2

timeout 240 "$G" -batch -nx -q "$VMLINUX" \
    -x /mnt/google/Sharp/SH-04L_030000/android/qemu-lab/gdb-02-locked.gdb 2>&1 | tail -45

echo
echo "--- serial tail (pi_demo should NOT have finished) ---"
tail -8 /tmp/qemu-lab.log

kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "exp2 done"
