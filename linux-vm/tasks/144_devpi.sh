set -u
O=$HOME/kbuild/boot/kernel.elf
echo "=== rt_mutex_adjust_pi full ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff800813b800 --stop-address=0xffffff800813b8a0 "$O" 2>/dev/null | sed -n '6,60p'
echo
echo "=== chain +0x130..+0x180 (设备版 waiter/lock 读取) ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff800813b8d0 --stop-address=0xffffff800813b9d0 "$O" 2>/dev/null | sed -n '6,70p'
