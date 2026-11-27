set -u
KL=$HOME/kbuild/lab
pkill -f qemu-system-aarch64 2>/dev/null; sleep 1
export LD_LIBRARY_PATH=$HOME/kbuild/tools/qemu/usr/lib/aarch64-linux-gnu:$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu:$HOME/kbuild/tools/qemu/usr/lib
export QEMU_DATADIR=$HOME/kbuild/tools/qemu/usr/share/qemu
nohup $HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64 \
  -M virt -cpu cortex-a72 -smp 2 -m 1G -nographic \
  -kernel "$KL/Image" -initrd "$KL/initramfs.cpio.gz" \
  -append "console=ttyAMA0 nokaslr" -nic none -s \
  > "$KL/qemu.log" 2>&1 &
sleep 10
echo "=== boot log tail ==="
tail -15 "$KL/qemu.log"
echo "=== running: $(ps aux | grep -c '[q]emu-system') ==="
