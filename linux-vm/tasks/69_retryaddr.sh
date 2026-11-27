set -u
K="$HOME/kbuild/src/linux-4.14.190"
echo "=== exact code 490-560 ==="
sed -n '490,560p' "$K/kernel/locking/rtmutex.c"
echo
echo "=== retry label line ==="
grep -n '^ retry:' "$K/kernel/locking/rtmutex.c"
grep -n '^ again:' "$K/kernel/locking/rtmutex.c"
