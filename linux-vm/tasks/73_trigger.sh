set -u
K="$HOME/kbuild/src/linux-4.14.190"
echo "=== __sched_setscheduler around the rt_mutex_adjust_pi call ==="
sed -n '4190,4250p' "$K/kernel/sched/core.c"
echo
echo "=== arm64 get_current ==="
sed -n '1,40p' "$K/arch/arm64/include/asm/current.h"
