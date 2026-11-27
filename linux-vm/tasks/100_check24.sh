set -u
O=$HOME/kbuild/boot
echo "=== what is at 0xffffff8009256458 (mislabeled __lock_text_start)? ==="
grep -E 'ffffff8009256458|ffffff80092565c0|ffffff80092566e0' "$O/device_syms.txt"
echo
echo "=== rt_mutex_adjust_pi ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff800813b7e0 --stop-address=0xffffff800813b890 "$O/kernel.elf" 2>/dev/null | sed -n '6,60p'
echo
echo "=== chain: writes to x24 anywhere in the function? ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff800813b890 --stop-address=0xffffff800813c060 "$O/kernel.elf" 2>/dev/null > /tmp/ch.txt
grep -nE '\bx24\b' /tmp/ch.txt | head -30
echo
echo "=== the retry loop body ==="
sed -n '/ffffff800813b990:/,/ffffff800813ba00:/p' /tmp/ch.txt | head -40
