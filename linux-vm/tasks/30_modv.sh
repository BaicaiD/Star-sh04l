set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"

echo "=== vmlinux.lds.S around rtic ==="
sed -n '55,90p' "$K/arch/arm64/kernel/vmlinux.lds.S"
echo
echo "=== exports of gsi_write_channel_scratch ==="
grep -rn 'gsi_write_channel_scratch' "$K/drivers/platform/msm/gsi/" | head -10
echo
echo "=== disabling CONFIG_MODVERSIONS ==="
scripts/config --file "$OUT/.config" -d MODVERSIONS
make -C "$K" O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig 2>&1 | tail -4
grep -n 'CONFIG_MODVERSIONS' "$OUT/.config" || echo "MODVERSIONS gone"
