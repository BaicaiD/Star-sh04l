set -u
O=$HOME/kbuild/boot
echo "=== _raw_spin_unlock_irq ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff80092566e0 --stop-address=0xffffff8009256728 "$O/kernel.elf" 2>/dev/null | sed -n '6,40p'
echo
echo "=== _raw_spin_trylock ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8009256458 --stop-address=0xffffff80092565c0 "$O/kernel.elf" 2>/dev/null | sed -n '6,40p'
