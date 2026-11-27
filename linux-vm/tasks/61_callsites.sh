set -u
K="$HOME/kbuild/src/linux-4.14.190"
echo "=== rt_mutex_adjust_prio_chain call sites ==="
grep -rn 'rt_mutex_adjust_prio_chain' "$K/kernel" "$K/include" | head
echo
echo "=== rt_mutex_setprio: where the chain is entered ==="
sed -n '/^void rt_mutex_setprio/,/^}/p' "$K/kernel/sched/core.c" | grep -n 'adjust_prio_chain\|pi_blocked_on\|top_waiter\|next_lock\|goto\|for (\|while (' | head -30
echo
echo "=== __sched_setscheduler: pi handling ==="
sed -n '/^static int __sched_setscheduler/,/^}/p' "$K/kernel/sched/core.c" | grep -n 'rt_mutex\|pi_task\|pi_blocked_on\|adjust_prio' | head -20
echo
echo "=== task_blocks_on_rt_mutex again loop ==="
sed -n '/^static int task_blocks_on_rt_mutex/,/^}/p' "$K/kernel/locking/rtmutex.c" | head -80
