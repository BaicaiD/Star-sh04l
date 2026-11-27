set -u
SH=/mnt/google/Sharp/SH-04L_030000/android
bash "$SH/qemu-lab/build-lab.sh" >/dev/null 2>&1
LAB=$HOME/kbuild/lab
Q=$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64
G=$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch
VMLINUX=$HOME/kbuild/qemu-out/vmlinux
QD=$HOME/kbuild/tools/qemu/usr/share/qemu
export LD_LIBRARY_PATH=$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu

pkill -f qemu-system-aarch64 2>/dev/null
sleep 1
"$Q" -M virt -cpu cortex-a72 -smp 2 -m 1024 -L "$QD" -net none \
     -kernel "$LAB/Image" -initrd "$LAB/initramfs.cpio.gz" \
     -append "console=ttyAMA0 nokaslr xprobe" \
     -nographic -s -S > /tmp/qemu-lab.log 2>&1 &
QPID=$!
sleep 2

timeout 200 "$G" -batch -nx -q "$VMLINUX" \
    -x "$SH/qemu-lab/gdb-06-cross.gdb" 2>&1 | sed -n '/targeting pid/,$p' | head -40

echo
echo "--- serial tail ---"
tail -5 /tmp/qemu-lab.log
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
