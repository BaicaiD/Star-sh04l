set -u
O=$HOME/kbuild/boot
echo "=== ___sys_sendmsg 0x18a..0x290 : locate native ctl/iov/address offsets ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8008f77170 --stop-address=0xffffff8008f772a0 "$O/kernel.elf" 2>/dev/null | sed -n '6,120p'
