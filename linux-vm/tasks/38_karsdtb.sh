set -u
O="$HOME/kbuild/out/arch/arm64/boot/dts/qcom"
ls -lh "$O" 2>/dev/null | grep -i 'kars\|sharp' || echo "no kars dtb found"
echo
echo "=== count of dtbs built ==="
ls "$O"/*.dtb 2>/dev/null | wc -l
echo
cp -f "$O"/sharp-sm8150-kars-mtp-overlay.dtb /mnt/google/Sharp/SH-04L_030000/android/build-out/ 2>/dev/null && echo "kars dtb copied" || echo "copy skipped"
ls -lh /mnt/google/Sharp/SH-04L_030000/android/build-out/
