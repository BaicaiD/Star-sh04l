set -u
L=/tmp/tarlist.txt
echo "=== top 2 levels ==="
awk -F/ 'NF>=3 {print $2"/"$3}' $L | sort | uniq -c | sort -rn | head -30
echo
echo "=== entries under kernel/ ==="
grep -c 'LINUX/android/kernel/' $L || true
echo "--- first 15 kernel paths ---"
grep 'LINUX/android/kernel/' $L | head -15
echo
echo "=== defconfigs ==="
grep -i 'defconfig' $L | head -40
echo
echo "=== clang / prebuilts ==="
grep -i 'prebuilts/clang' $L | head -6
grep -ci 'prebuilts/clang' $L || true
echo
echo "=== any build scripts at LINUX/android ==="
grep -E '^SH-04L_030000/LINUX/android/[^/]+$' $L | head -40
echo
echo "=== gcc dirs ==="
grep -i 'prebuilts/gcc' $L | head -6
