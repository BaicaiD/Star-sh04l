set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
echo "=== dts vendor dirs ==="
ls -1 "$K/arch/arm64/boot/dts/" 2>/dev/null | head -20
echo
echo "=== kars / sm8150 dts files ==="
find "$K/arch/arm64/boot/dts" -iname '*kars*' -o -iname '*sm8150*' 2>/dev/null | head -20
echo "count: $(find "$K/arch/arm64/boot/dts" -iname '*kars*' 2>/dev/null | wc -l)"
echo
echo "=== dtb build attempt (kars) ==="
cd "$K"
make O="$HOME/kbuild/out" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=aarch64-linux-gnu-gcc dtbs 2>&1 | tail -12
echo "rc=$?"
ls "$HOME/kbuild/out/arch/arm64/boot/dts/" 2>/dev/null | head
