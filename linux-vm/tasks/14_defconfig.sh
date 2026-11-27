set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-
mkdir -p "$OUT"
cd "$K" || exit 1

echo "=== toolchain ==="
${CROSS_COMPILE}gcc --version | head -1
${CROSS_COMPILE}ld --version | head -1
echo
echo "=== -Werror in tree ==="
grep -rn -- '-Werror' Makefile Kbuild 2>/dev/null | head -10
echo
echo "=== kars_defconfig (head) ==="
head -15 arch/arm64/configs/vendor/kars_defconfig
echo "lines: $(wc -l < arch/arm64/configs/vendor/kars_defconfig)"
echo
echo "=== defconfig ==="
make O="$OUT" ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" vendor/kars_defconfig 2>&1 | tail -25
echo "defconfig rc=$?"
ls -l "$OUT/.config" 2>/dev/null
