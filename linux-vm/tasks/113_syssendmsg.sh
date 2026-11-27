set -u
O=$HOME/kbuild/boot
echo "=== exact bl targets inside SyS_sendmsg (0xffffff8008f773e8 .. 0x8f774e8) ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8008f773e8 --stop-address=0xffffff8008f774f0 "$O/kernel.elf" 2>/dev/null \
 | grep -E 'bl\s|^ffffff8008f77' | sed 's/^/  /' | tail -40
echo
echo "=== symbol boundaries around it ==="
grep -n 'ffffff8008f77' "$O/device_syms.txt" | awk '$2=="T"||$2=="t"' | head -20
