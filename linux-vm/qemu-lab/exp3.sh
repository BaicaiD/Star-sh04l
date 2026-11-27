#!/bin/bash
# Experiment 3: measure how deep __sched_setscheduler()/the PI chain reach
# into the kernel stack -- i.e. how much of the stack a fake rt_mutex must
# survive -- and check whether a zeroed fake lock keeps wait_lock == 0.
set -u

LAB=${LAB:-$HOME/kbuild/lab}
Q=${Q:-$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64}
G=${G:-$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch}
VMLINUX=${VMLINUX:-$HOME/kbuild/qemu-out/vmlinux}
QD=${QD:-$HOME/kbuild/tools/qemu/usr/share/qemu}
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH:-$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu}

pkill -f qemu-system-aarch64 2>/dev/null
sleep 1
rm -f /tmp/qemu-lab.log /tmp/stack_after.bin

"$Q" -M virt -cpu cortex-a72 -smp 2 -m 1024 \
     -L "$QD" -net none \
     -kernel "$LAB/Image" -initrd "$LAB/initramfs.cpio.gz" \
     -append "console=ttyAMA0 nokaslr probe" \
     -nographic -s -S > /tmp/qemu-lab.log 2>&1 &
QPID=$!
sleep 2

timeout 240 "$G" -batch -nx -q "$VMLINUX" \
    -x /mnt/google/Sharp/SH-04L_030000/android/qemu-lab/gdb-03-depth.gdb 2>&1 | tail -40

kill $QPID 2>/dev/null
wait $QPID 2>/dev/null

echo
echo "=== stack pattern analysis ==="
python3 - <<'PY'
import sys
try:
    data = open('/tmp/stack_after.bin','rb').read()
except FileNotFoundError:
    print("no dump"); sys.exit()

n = len(data)
pat = 0xAA

# our deliberate fake-structure writes (offsets 0x200..0x220 and 0x400..0x450)
def deliberate(off):
    return (0x1f8 <= off < 0x220) or (0x3f8 <= off < 0x450)

# find the boundary: highest offset such that everything below is pattern
first_clobber = None
for i in range(n):
    if data[i] != pat and not deliberate(i):
        first_clobber = i
        break

print("dump size: %d bytes" % n)
if first_clobber is None:
    print("nothing was overwritten (unexpected)")
else:
    print("first byte not 0xAA at offset 0x%x" % first_clobber)
    # count how many bytes above are clobbered
    clob = sum(1 for i in range(first_clobber, n) if data[i] != pat and not deliberate(i))
    print("clobbered bytes above that: %d of %d" % (clob, n - first_clobber))
    print("=> the sched path reached down to offset 0x%x from sp0" % first_clobber)
PY
echo
echo "--- serial tail ---"
tail -6 /tmp/qemu-lab.log
