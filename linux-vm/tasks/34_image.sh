set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
cd "$K" || exit 1

make O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon -j12 Image.gz 2>&1 | tail -12
echo "RC=$?"
echo
echo "=== outputs ==="
ls -lh "$OUT/arch/arm64/boot/Image" "$OUT/arch/arm64/boot/Image.gz" "$OUT/vmlinux" "$OUT/System.map" 2>/dev/null
echo
echo "=== vmlinux type ==="
file "$OUT/vmlinux"
echo
echo "=== version string ==="
strings "$OUT/vmlinux" | grep -m2 'Linux version 4.14.190'
echo
echo "=== key config vs device expectations ==="
grep -E '^CONFIG_(KALLSYMS_ALL|RANDOMIZE_BASE|ARM64_VA_BITS|MODULE_SIG_FORCE|VMAP_STACK|ARM64_PAN|MODVERSIONS)=' "$OUT/.config" || true
echo
echo "=== sha256 ==="
sha256sum "$OUT/arch/arm64/boot/Image.gz" "$OUT/vmlinux" 2>/dev/null
