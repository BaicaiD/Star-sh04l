set -u
echo "=== home dirs ==="
ls ~ 2>/dev/null
echo "=== find qemu-lab dirs ==="
find ~ -maxdepth 4 -type d -name 'qemu*' 2>/dev/null | head -20
echo "=== find kernels / initramfs ==="
find ~ -maxdepth 5 \( -name 'initramfs*' -o -name 'bzImage*' -o -name 'run-qemu.sh' \) 2>/dev/null | head -20
echo "=== qemu binary ==="
ls ~/kbuild/tools/qemu/usr/bin/qemu-system-aarch64 2>/dev/null || which qemu-system-aarch64 || echo "NO QEMU"
