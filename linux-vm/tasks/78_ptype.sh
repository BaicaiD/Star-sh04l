set -u
G=$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch
V=$HOME/kbuild/qemu-out/vmlinux
G1=$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch
echo "=== vanilla build: rt_mutex_waiter offsets ==="
"$G" -batch -nx -q "$V" -ex 'ptype /o struct rt_mutex_waiter' 2>&1 | head -30
echo
echo "=== vanilla build: rt_mutex ==="
"$G" -batch -nx -q "$V" -ex 'ptype /o struct rt_mutex' 2>&1 | head -20
echo
echo "=== vanilla build: task_struct key fields ==="
"$G" -batch -nx -q "$V" \
  -ex 'p &((struct task_struct *)0)->pi_blocked_on' \
  -ex 'p &((struct task_struct *)0)->stack' \
  -ex 'p &((struct task_struct *)0)->prio' 2>&1 | head -10
