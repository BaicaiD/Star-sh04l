set -u
O=$HOME/kbuild/boot
echo "=== __sys_sendmsg (0xffffff8008f77038) ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8008f77038 --stop-address=0xffffff8008f77110 "$O/kernel.elf" 2>/dev/null | sed -n '6,40p'
echo
echo "=== SyS_sendmsg (0xffffff8008f773e8) ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8008f773e8 --stop-address=0xffffff8008f77460 "$O/kernel.elf" 2>/dev/null | sed -n '6,30p'
echo
echo "=== SyS_futex + entry for reference ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff800817ae08 --stop-address=0xffffff800817ae70 "$O/kernel.elf" 2>/dev/null | sed -n '6,20p'
