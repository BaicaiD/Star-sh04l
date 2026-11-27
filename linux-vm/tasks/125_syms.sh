set -u
O=$HOME/kbuild/qemu-out/vmlinux
echo "=== qemu kernel symbol addresses ==="
for s in rt_mutex_adjust_prio_chain _raw_spin_trylock _raw_spin_unlock_irq rt_mutex_adjust_pi; do
  a=$(aarch64-linux-gnu-nm "$O" 2>/dev/null | grep -iE " [tT] $s\$" | head -1 | awk '{print $1}')
  echo "  $s = 0x$a"
done
echo
echo "=== chain body around trylock (relative) ==="
a=$(aarch64-linux-gnu-nm "$O" 2>/dev/null | grep -E ' [tT] rt_mutex_adjust_prio_chain$' | awk '{print $1}')
echo "chain base = 0x$a"
