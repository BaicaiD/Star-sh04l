set -u
echo "=== kernel ==="
cat "$HOME/kbuild/qemu-build.done" 2>/dev/null || echo RUNNING
tail -3 "$HOME/kbuild/qemu-build.log" 2>/dev/null
grep -cE 'error:' "$HOME/kbuild/qemu-build.log" 2>/dev/null || true
echo
echo "=== busybox ==="
cat "$HOME/kbuild/bb-build.done" 2>/dev/null || echo RUNNING
tail -3 "$HOME/kbuild/bb-build.log" 2>/dev/null
echo
echo "=== image? ==="
ls -lh "$HOME/kbuild/qemu-out/arch/arm64/boot/Image" 2>/dev/null || echo "not yet"
ls -lh "$HOME/kbuild/src/busybox-1.36.1/busybox" 2>/dev/null || echo "busybox not yet"
