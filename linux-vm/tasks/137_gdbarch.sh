set -u
KL=$HOME/kbuild/lab
GD=$HOME/kbuild/tools/gdbm/usr/bin/gdb-multiarch
export LD_LIBRARY_PATH=$HOME/kbuild/tools/gdbm/usr/lib/x86_64-linux-gnu:$HOME/kbuild/tools/gdbm/usr/lib

cd "$KL/root"
chmod 755 init 2>/dev/null
cd "$KL"
rm -f initramfs.cpio.gz
find root -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > initramfs.cpio.gz
ls -la initramfs.cpio.gz

pkill -f qemu-system-aarch64 2>/dev/null; sleep 1
export LD_LIBRARY_PATH=$HOME/kbuild/tools/qemu/usr/lib/aarch64-linux-gnu:$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu:$HOME/kbuild/tools/qemu/usr/lib
export QEMU_DATADIR=$HOME/kbuild/tools/qemu/usr/share/qemu
nohup $HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64 \
  -M virt -cpu cortex-a72 -smp 2 -m 1G -nographic \
  -kernel "$KL/Image" -initrd "$KL/initramfs.cpio.gz" \
  -append "console=ttyAMA0 nokaslr" -nic none -s -S \
  > "$KL/qemu.log" 2>&1 &
sleep 3
echo "qemu running: $(ps aux | grep -c '[q]emu-system')"

cat > "$KL/gdb-run.txt" <<'EOF'
set pagination off
set confirm off
set architecture aarch64
target remote :1234
set $chain = 0xffffff80081173a0
printf "connected, chain=%lx\n", $chain
# 反汇编确认 trylock 位置
disassemble /r $chain, $chain+0x60
detach
quit
EOF
timeout 40 "$GD" -q -batch -x "$KL/gdb-run.txt" "$HOME/kbuild/qemu-out/vmlinux" 2>&1 | grep -v '^warning' | head -40
