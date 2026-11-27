set -u
K="$HOME/kbuild/src/linux-4.14.190"
echo "=== rt_mutex_adjust_pi ==="
sed -n '/^void rt_mutex_adjust_pi/,/^}/p' "$K/kernel/locking/rtmutex.c"
echo
echo "=== rt_mutex_adjust_prio_chain: control flow skeleton ==="
awk 'NR>=448 && NR<=760' "$K/kernel/locking/rtmutex.c" | grep -n 'retry\|goto \|^	if\|^	}\|return\|top_waiter\|trylock\|next_lock\|chain_walk' | head -60
