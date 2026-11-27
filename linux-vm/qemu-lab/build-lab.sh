#!/bin/bash
# Build the initramfs lab image on the VM (run from anywhere).
#   ./build-lab.sh
set -eu

SH=${SH:-/mnt/google/Sharp/SH-04L_030000/android}
LAB=${LAB:-$HOME/kbuild/lab}
BB=${BB:-$HOME/kbuild/src/busybox-1.36.1/busybox}
IMG=${IMG:-$HOME/kbuild/qemu-out/arch/arm64/boot/Image}

[ -f "$IMG" ] || { echo "missing kernel: $IMG"; exit 1; }
[ -x "$BB" ]  || { echo "missing busybox: $BB"; exit 1; }

rm -rf "$LAB"
mkdir -p "$LAB/root/bin" "$LAB/root/proc" "$LAB/root/sys" "$LAB/root/dev" "$LAB/root/tmp"

install -m 0755 "$SH/qemu-lab/init" "$LAB/root/init"
cp "$BB" "$LAB/root/bin/busybox"

aarch64-linux-gnu-gcc -static -O0 -g -o "$LAB/root/pi_demo" \
    "$SH/qemu-lab/pi_demo.c" -lpthread

aarch64-linux-gnu-gcc -static -O0 -g -o "$LAB/root/st_probe" \
    "$SH/qemu-lab/st_probe.c"

aarch64-linux-gnu-gcc -static -O0 -g -o "$LAB/root/x_probe" \
    "$SH/qemu-lab/x_probe.c" -lpthread

aarch64-linux-gnu-gcc -static -O0 -g -o "$LAB/root/c_probe" \
    "$SH/qemu-lab/c_probe.c"

ln -sf busybox "$LAB/root/bin/sh"
cp "$IMG" "$LAB/Image"

cd "$LAB/root"
find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > "$LAB/initramfs.cpio.gz"

echo
ls -lh "$LAB/Image" "$LAB/initramfs.cpio.gz"
echo "initramfs entries: $(cd "$LAB/root" && find . | wc -l)"
