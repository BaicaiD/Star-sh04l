set -u
echo "=== lab dir ==="
ls -la ~/kbuild/lab/ | head -30
echo "=== qemu-out kernel ==="
ls -la ~/kbuild/qemu-out/arch/arm64/boot/Image* ~/kbuild/qemu-out/vmlinux 2>/dev/null
echo "=== scripts ==="
ls ~/kbuild/lab/*.sh ~/kbuild/*.sh 2>/dev/null
echo "=== gdb files ==="
ls ~/kbuild/lab/gdb-* 2>/dev/null | head
