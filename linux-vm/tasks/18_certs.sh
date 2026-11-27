set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
L=/tmp/tarlist.txt
echo "=== non-kernel entries (top of LINUX/android) ==="
grep -v 'LINUX/android/kernel/' $L | awk -F/ 'NF>=4{print $4}' | sort | uniq -c | sort -rn | head -20
echo
echo "=== build/target/product/security in tarball? ==="
grep 'build/target/product/security' $L | head -20
echo "count: $(grep -c 'build/target/product/security' $L || true)"
echo
echo "=== certs/Makefile ==="
cat "$K/certs/Makefile"
echo
echo "=== relevant .config ==="
grep -E 'CONFIG_(MODULE_SIG|SYSTEM_TRUSTED|SYSTEM_BLACKLIST|INTEGRITY)' "$HOME/kbuild/out/.config"
