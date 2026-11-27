set -u
O=$HOME/kbuild/boot
F=0xffffff800813b890
T=0xffffff800813bb40
echo "=== rt_mutex_adjust_prio_chain (device image) ==="
aarch64-linux-gnu-objdump -d --start-address=$F --stop-address=$T "$O/kernel.elf" 2>/dev/null | head -120
echo
echo "=== calls to _raw_spin_unlock_irq (0xffffff80092566e0) inside range ==="
aarch64-linux-gnu-objdump -d --start-address=$F --stop-address=$T "$O/kernel.elf" 2>/dev/null | grep -n '92566e0'
