set -u
KL=$HOME/kbuild/lab
cd "$KL/root"
echo "=== root contents ==="
ls -la
rm -f "$KL/initramfs.cpio.gz"
# 必须在 root 目录内部打包（-print .），这样 init 位于 cpio 根
find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > "$KL/initramfs.cpio.gz"
ls -la "$KL/initramfs.cpio.gz"
echo "=== verify init at root ==="
zcat "$KL/initramfs.cpio.gz" | cpio -t 2>/dev/null | head -10
