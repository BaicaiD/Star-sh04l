set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
SH=/mnt/google/Sharp/SH-04L_030000/android

echo "=== shared path check ==="
ls -d "$SH" 2>/dev/null && echo "share OK" || { echo "share MISSING"; exit 1; }

echo
echo "=== dts present in tarball? ==="
grep -c 'arch/arm64/boot/dts' /tmp/tarlist.txt || true
grep 'arch/arm64/boot/dts' /tmp/tarlist.txt | head -3
ls -d "$K/arch/arm64/boot/dts" 2>/dev/null || echo "NO dts dir in tree"

echo
echo "=== copying artifacts to shared folder ==="
mkdir -p "$SH/build-out"
cp -f "$OUT/arch/arm64/boot/Image.gz" "$SH/build-out/"
cp -f "$OUT/arch/arm64/boot/Image"    "$SH/build-out/"
cp -f "$OUT/vmlinux"                  "$SH/build-out/"
cp -f "$OUT/System.map"               "$SH/build-out/"
cp -f "$OUT/.config"                  "$SH/build-out/kars_built.config"
ls -lh "$SH/build-out/"
echo
echo "=== sha256 (for verification on the Windows side) ==="
sha256sum "$SH/build-out/"*
