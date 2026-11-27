set -u
OUT="$HOME/kbuild/out"
G="$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch"
cd "$OUT" || exit 1

run() { echo "--- $*"; "$G" -batch -nx -q vmlinux "$@" 2>&1 | grep -v '^$'; echo; }

echo "=== struct rt_mutex_waiter ==="
"$G" -batch -nx -q vmlinux -ex 'ptype /o struct rt_mutex_waiter' 2>&1 | head -40
echo
echo "=== struct rt_mutex ==="
"$G" -batch -nx -q vmlinux -ex 'ptype /o struct rt_mutex' 2>&1 | head -30
echo
echo "=== key task_struct fields ==="
"$G" -batch -nx -q vmlinux \
  -ex 'p &((struct task_struct *)0)->pi_blocked_on' \
  -ex 'p &((struct task_struct *)0)->cred' \
  -ex 'p &((struct task_struct *)0)->mm' \
  -ex 'p &((struct task_struct *)0)->comm' \
  -ex 'p sizeof(struct task_struct)' 2>&1 | head -30
echo
echo "=== symbols ==="
"$G" -batch -nx -q vmlinux \
  -ex 'p &selinux_state' \
  -ex 'p &init_task' \
  -ex 'p &rt_mutex_adjust_prio_chain' \
  -ex 'p &__rb_erase_augmented' \
  -ex 'p &init_cred' 2>&1 | head -20
