set -u
O=$HOME/kbuild/boot
echo "=== ___sys_sendmsg: tail half ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8008f772f0 --stop-address=0xffffff8008f773e8 "$O/kernel.elf" 2>/dev/null | sed -n '6,80p'
echo
echo "=== any move_addr_to_kernel call in whole kernel image? ==="
grep -E ' move_addr_to_kernel$' "$O/device_syms.txt"
