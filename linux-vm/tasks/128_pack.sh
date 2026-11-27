set -u
KL=$HOME/kbuild/lab
QEMU=$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64
export PATH=$HOME/kbuild/tools/qemu/usr/bin:$PATH

cd "$KL/root"
find . -mindepth 1 -maxdepth 1 ! -name 'qemu_min' -exec rm -rf {} + 2>/dev/null
mkdir -p bin proc sys dev etc tmp
cp qemu_min bin/
cat > etc/inittab <<'EOF'
::sysinit:/bin/sh -c 'mount -t proc none /proc; mount -t sysfs none /sys; mount -t devtmpfs none /dev'
::respawn:/bin/qemu_min
EOF
cat > init <<'EOF'
#!/bin/sh
mount -t proc none /proc 2>/dev/null
mount -t sysfs none /sys 2>/dev/null
mount -t devtmpfs none /dev 2>/dev/null
exec /bin/qemu_min
EOF
chmod 755 init bin/qemu_min

cd "$KL"
find root -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > initramfs.cpio.gz
ls -la initramfs.cpio.gz
echo "=== initramfs rebuilt ==="
