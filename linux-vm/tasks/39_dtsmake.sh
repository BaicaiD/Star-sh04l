set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
echo "=== kars in dts Makefile ==="
grep -n 'kars' "$K/arch/arm64/boot/dts/qcom/Makefile" | head
echo
echo "=== how overlays are built ==="
grep -n 'dtc_overlay\|CONFIG_BUILD_ARM64_DT_OVERLAY\|dtbo' "$K/arch/arm64/boot/dts/qcom/Makefile" | head -10
echo
echo "=== the kars overlay dts head ==="
head -20 "$K/arch/arm64/boot/dts/qcom/sharp-sm8150-kars-mtp-overlay.dts"
echo
echo "=== dtb-y count ==="
grep -c 'dtb-\$(CONFIG_ARCH_SM8150)' "$K/arch/arm64/boot/dts/qcom/Makefile" || true
