set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"

echo "=== gcc default PIE? ==="
aarch64-linux-gnu-gcc -v 2>&1 | tr ' ' '\n' | grep -i 'default-pie\|default-ssp\|enable-default' | head
echo
echo "=== arch/arm64 Makefile: pie / LDFLAGS ==="
grep -n 'pie\|LDFLAGS\|KBUILD_LDFLAGS' "$K/arch/arm64/Makefile" | head -20
echo
echo "=== top Makefile KBUILD_LDFLAGS ==="
grep -n 'KBUILD_LDFLAGS\|ld_flags' "$K/Makefile" | head -20
echo
echo "=== who references .bss.rtic ==="
grep -rn 'bss.rtic\|rtic' "$K/security/selinux/hooks.c" | head -10
sed -n '100,120p' "$K/security/selinux/hooks.c"
echo
echo "=== actual link command (V=1, tail) ==="
make -C "$K" O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon V=1 vmlinux 2>&1 | grep -E 'aarch64-linux-gnu-ld .*vmlinux' | head -1 | cut -c1-600
