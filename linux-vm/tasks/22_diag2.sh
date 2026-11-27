set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
L=/tmp/tarlist.txt

echo "=== any path containing sha / sharp in tree ==="
find "$K" -path '*sharp*' | head -20
echo
echo "=== control.c include block ==="
sed -n '25,45p' "$K/sound/core/control.c"
echo
echo "=== symbols used from that header (grep in control.c) ==="
grep -nE 'sha_|SHP_|sharp' "$K/sound/core/control.c" | head -30
echo
echo "=== gcc-wrapper in tree? ==="
ls -l "$K/scripts/gcc-wrapper.py" 2>/dev/null || echo "no gcc-wrapper.py"
grep -n 'gcc-wrapper\|forbidden warning' "$K/Makefile" "$K/scripts/Makefile.build" 2>/dev/null | head
echo
echo "=== CC definition in Makefile ==="
grep -n '^CC\b\|^CC =\|^CC\t\|CC.*wrapper' "$K/Makefile" | head
