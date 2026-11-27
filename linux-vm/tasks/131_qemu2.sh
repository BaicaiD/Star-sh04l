set -u
KL=$HOME/kbuild/lab
QEMU=$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64
export LD_LIBRARY_PATH=$HOME/kbuild/tools/qemu/usr/lib/aarch64-linux-gnu:$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu:$HOME/kbuild/tools/qemu/usr/lib
export QEMU_DATADIR=$HOME/kbuild/tools/qemu/usr/share/qemu

pkill -f qemu-system-aarch64 2>/dev/null
sleep 1

nohup "$QEMU" \
  -M virt -cpu cortex-a72 -smp 2 -m 1G -nographic \
  -kernel "$KL/Image" \
  -initrd "$KL/initramfs.cpio.gz" \
  -append "console=ttyAMA0 nokaslr quiet" \
  -nic none \
  -s -S \
  > "$KL/qemu.log" 2>&1 &

echo "qemu pid=$!"
sleep 4
echo "--- log ---"
tail -8 "$KL/qemu.log" 2>/dev/null
echo "--- running count ---"
ps aux | grep -c '[q]emu-system'
