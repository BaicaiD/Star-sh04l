set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
SH=/mnt/google/Sharp/SH-04L_030000/android/build-out
grep -n 'BUILD_ARM64_DT_OVERLAY' "$OUT/.config" || echo "not set in .config"
cd "$K" || exit 1
make O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=aarch64-linux-gnu-gcc CONFIG_BUILD_ARM64_DT_OVERLAY=y dtbs 2>&1 | grep -iE 'kars|error|Error' | head -10
echo "rc=$?"
echo
echo "=== kars dtbo ==="
ls -lh "$OUT/arch/arm64/boot/dts/qcom/" | grep -i kars
cp -fv "$OUT/arch/arm64/boot/dts/qcom/sharp-sm8150-kars-mtp-overlay.dtbo" "$SH/" 2>/dev/null
ls -lh "$SH/"
