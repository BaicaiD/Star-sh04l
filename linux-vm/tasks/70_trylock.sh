set -u
K="$HOME/kbuild/src/linux-4.14.190"
echo "=== 560-640 (requeue + trylock) ==="
sed -n '560,640p' "$K/kernel/locking/rtmutex.c"
echo
echo "=== 440-500 (head of function) ==="
sed -n '448,500p' "$K/kernel/locking/rtmutex.c"
