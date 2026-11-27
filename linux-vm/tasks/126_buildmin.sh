set -u
KL=$HOME/kbuild/lab
cp /mnt/qemu_min.c "$KL/root/qemu_min.c" 2>/dev/null || cp ~/qemu_min.c "$KL/root/qemu_min.c"
cd "$KL/root"
aarch64-linux-gnu-gcc -static -O1 -pthread -o qemu_min qemu_min.c 2>&1 | head -20 && echo "BUILD OK"
ls -la qemu_min
