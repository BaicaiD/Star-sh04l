set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
echo "=== arch/arm64/configs/vendor ==="
ls -1 "$K/arch/arm64/configs/vendor/" 2>/dev/null | head -80
echo
echo "=== candidates: kona / sharp / sh04 / kars ==="
ls -1 "$K/arch/arm64/configs/vendor/" 2>/dev/null | grep -iE 'kona|sharp|sh04|kars|sm8150'
echo
echo "=== build.config.common ==="
cat "$K/build.config.common" 2>/dev/null
echo
echo "=== build.config.aarch64 ==="
cat "$K/build.config.aarch64" 2>/dev/null
echo
echo "=== AndroidKernel.mk (head 60) ==="
head -60 "$K/AndroidKernel.mk" 2>/dev/null
