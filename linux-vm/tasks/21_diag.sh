set -u
OUT="$HOME/kbuild/out"
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
L=/tmp/tarlist.txt

echo "=== real error lines ==="
grep -nE 'error:|fatal error' "$OUT/build.log" | head -20
echo
echo "=== context around first error ==="
sed -n '125,145p' "$OUT/build.log"
echo
echo "=== context around mhi error ==="
sed -n '180,200p' "$OUT/build.log"
echo
echo "=== context around net-traces ==="
sed -n '670,700p' "$OUT/build.log"
echo
echo "=== does include/sharp exist in tree? ==="
ls -d "$K/include/sharp" 2>/dev/null || echo "NO include/sharp"
find "$K" -name 'shaudio_sdm845.h' 2>/dev/null | head
echo
echo "=== tarball: any sharp/ headers ==="
grep -c 'shaudio_sdm845' $L || true
grep 'include/sharp' $L | head -10
