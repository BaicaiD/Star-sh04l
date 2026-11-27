set -u
K="$HOME/kbuild/src/linux-4.14.190"
echo "=== labels in rt_mutex_adjust_prio_chain ==="
grep -n '^ again:\|^ retry:\|^out_unlock_pi:\|^out_put_task:\|^ *out_unlock_pi:\|^ *out_put_task:' "$K/kernel/locking/rtmutex.c"
echo
echo "=== requeue region 700-790 ==="
sed -n '700,790p' "$K/kernel/locking/rtmutex.c" | grep -n 'goto\|if (\|return\|rt_mutex_enqueue\|rt_mutex_dequeue\|wake_up' | head -30
