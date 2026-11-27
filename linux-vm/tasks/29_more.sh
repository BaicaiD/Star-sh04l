set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"

echo "=== shared folder ==="
ls -d /mnt/google/* 2>/dev/null || echo "no /mnt/google"
ls /mnt/google/sharp 2>/dev/null | head -10 || true
ls /mnt/google/shape 2>/dev/null | head -10 || true
echo
echo "=== __rticdata definition ==="
grep -rn '__rticdata' "$K/include" "$K/arch/arm64/include" 2>/dev/null | head -5
echo
echo "=== .rtic in linker script ==="
grep -rn 'rtic' "$K/arch/arm64/kernel/vmlinux.lds.S" | head
echo
echo "=== gsi.o crc symbol ==="
readelf -sW "$OUT/drivers/platform/msm/gsi/gsi.o" 2>/dev/null | grep -i 'crc_gsi_write_channel_scratch' | head
echo
echo "=== count COMMON symbols in gsi.o ==="
readelf -sW "$OUT/drivers/platform/msm/gsi/gsi.o" 2>/dev/null | awk '$4=="COMMON"' | wc -l
echo
echo "=== link flags actually used ==="
grep -n 'no-apply-dynamic-relocs\|-shared\|-Bsymbolic' "$K/arch/arm64/Makefile"
