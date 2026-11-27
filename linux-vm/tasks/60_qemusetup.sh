set -u
cd "$HOME/kbuild/src" || exit 1

echo "=== download ==="
[ -f linux-4.14.190.tar.xz ] || curl -fsSL -o linux-4.14.190.tar.xz https://cdn.kernel.org/pub/linux/kernel/v4.x/linux-4.14.190.tar.xz
[ -f busybox-1.36.1.tar.bz2 ] || curl -fsSL -o busybox-1.36.1.tar.bz2 https://busybox.net/downloads/busybox-1.36.1.tar.bz2
ls -lh linux-4.14.190.tar.xz busybox-1.36.1.tar.bz2

echo
echo "=== extract ==="
[ -d linux-4.14.190 ] || tar xf linux-4.14.190.tar.xz
[ -d busybox-1.36.1 ] || tar xf busybox-1.36.1.tar.bz2
ls -d linux-4.14.190 busybox-1.36.1

export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
export K=$HOME/kbuild/src/linux-4.14.190
export OUT=$HOME/kbuild/qemu-out
mkdir -p "$OUT"

echo
echo "=== kernel config ==="
make -C "$K" O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig >/dev/null 2>&1
"$K/scripts/config" --file "$OUT/.config" \
  -e PREEMPT -e DEBUG_KERNEL -e DEBUG_INFO -e KALLSYMS_ALL -e VMAP_STACK \
  -e DEBUG_ATOMIC_SLEEP -e GDB_SCRIPTS -e DEBUG_INFO_DWARF4 \
  -d RANDOMIZE_BASE -e ARM64_VA_BITS_39 -d ARM64_VA_BITS_48 \
  -e SERIAL_AMBA_PL011 -e SERIAL_AMBA_PL011_CONSOLE
make -C "$K" O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig >/dev/null 2>&1
grep -E '^CONFIG_(PREEMPT|DEBUG_INFO|KALLSYMS_ALL|VMAP_STACK|ARM64_VA_BITS|RANDOMIZE_BASE|SERIAL_AMBA_PL011)=' "$OUT/.config"

echo
echo "=== launching builds ==="
nohup bash -c "make -C '$K' O='$OUT' ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- KCFLAGS=-fcommon -j10 Image > $HOME/kbuild/qemu-build.log 2>&1; echo RC=\$? > $HOME/kbuild/qemu-build.done" >/dev/null 2>&1 &
echo "kernel build pid=$!"
nohup bash -c "cd $HOME/kbuild/src/busybox-1.36.1 && make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig >/dev/null 2>&1 && sed -i 's/^# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config && make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j2 > $HOME/kbuild/bb-build.log 2>&1; echo RC=\$? > $HOME/kbuild/bb-build.done" >/dev/null 2>&1 &
echo "busybox build pid=$!"
