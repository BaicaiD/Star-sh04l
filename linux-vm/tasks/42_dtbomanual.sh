set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
SH=/mnt/google/Sharp/SH-04L_030000/android/build-out
echo "=== pm8150.dtsi lines 15-25 ==="
sed -n '15,25p' "$K/arch/arm64/boot/dts/qcom/pm8150.dtsi"
echo
echo "=== manual cpp + dtc for kars overlay ==="
cd "$K" || exit 1
INCS="-I$K/arch/arm64/boot/dts -I$K/arch/arm64/boot/dts/qcom -I$K/include -I$OUT/include -I$K/scripts/dtc/include-prefixes"
aarch64-linux-gnu-gcc -E -nostdinc $INCS -undef -D__DTS__ -x assembler-with-cpp \
  arch/arm64/boot/dts/qcom/sharp-sm8150-kars-mtp-overlay.dts -o /tmp/kars.pp.dts 2>&1 | head -5
echo "cpp done"
"$OUT/scripts/dtc/dtc" -@ -I dts -O dtb -o "$SH/sharp-sm8150-kars-mtp-overlay.dtbo" /tmp/kars.pp.dts 2>&1 | head -10
echo "dtc rc=$?"
ls -lh "$SH/sharp-sm8150-kars-mtp-overlay.dtbo" 2>/dev/null || echo "no dtbo produced"
