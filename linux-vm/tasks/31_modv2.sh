set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"

sed -i 's/^CONFIG_MODVERSIONS=y/# CONFIG_MODVERSIONS is not set/' "$OUT/.config"
make -C "$K" O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig 2>&1 | tail -3
echo "MODVERSIONS now: $(grep -n 'CONFIG_MODVERSIONS' "$OUT/.config" || echo 'not set')"
echo
echo "=== RTIC_BSS usage in vmlinux.lds.S ==="
grep -n 'RTIC_BSS' "$K/arch/arm64/kernel/vmlinux.lds.S"
echo
echo "=== .bss section in SECTIONS ==="
grep -n -A14 '^	\.bss' "$K/arch/arm64/kernel/vmlinux.lds.S" | head -40
echo
echo "=== BSS_SECTION macro ==="
grep -n -B2 -A25 'define BSS_SECTION' "$K/include/asm-generic/vmlinux.lds.h" | head -50
