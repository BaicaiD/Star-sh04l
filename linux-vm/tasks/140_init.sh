set -u
KL=$HOME/kbuild/lab
mkdir -p "$KL/root/proc" "$KL/root/sys" "$KL/root/dev"
# 用 qemu_min 本身当 init（它是静态二进制，会一直运行）
cd "$KL/root"
rm -f init
cp qemu_min init
chmod 755 init
ls -la init
rm -f "$KL/initramfs.cpio.gz"
find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > "$KL/initramfs.cpio.gz"
ls -la "$KL/initramfs.cpio.gz"
