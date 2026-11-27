set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
D="$HOME/kbuild/upstream"
echo "=== sched/core.c diff hunks ==="
diff -u "$K/kernel/sched/core.c" "$D/kernel_sched_core.c" > /tmp/sc.txt 2>&1 || true
echo "diff lines: $(wc -l < /tmp/sc.txt)"
echo "hunks: $(grep -c '^@@' /tmp/sc.txt || echo 0)"
echo
echo "=== touched line ranges (first 25 hunks) ==="
grep '^@@' /tmp/sc.txt | head -25
echo
echo "=== is __sched_setscheduler area touched? ==="
grep -n '__sched_setscheduler\|rt_mutex_adjust_prio_chain\|rt_mutex_setprio' "$K/kernel/sched/core.c" | head
echo
echo "--- upstream positions ---"
grep -n '__sched_setscheduler\|rt_mutex_adjust_prio_chain\|rt_mutex_setprio' "$D/kernel_sched_core.c" | head
echo
echo "=== hunk headers covering those lines ==="
grep '^@@' /tmp/sc.txt | awk -F'[+,]' '{print $2}' | head -40
