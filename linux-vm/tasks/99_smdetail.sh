set -u
O=$HOME/kbuild/boot
A=0xffffff8008f77110
B=0xffffff8008f77300
aarch64-linux-gnu-objdump -d --start-address=$A --stop-address=$B "$O/kernel.elf" 2>/dev/null \
 | sed -n '1,200p' | grep -E '^\s*ffffff|^ffffff' | sed 's/^/  /'
echo
echo "=== call targets (bl) with preceding 4 instructions ==="
aarch64-linux-gnu-objdump -d --start-address=$A --stop-address=$B "$O/kernel.elf" 2>/dev/null > /tmp/sm.txt
python3 - <<'PY'
import re
lines=[l.rstrip() for l in open('/tmp/sm.txt')]
idx=[i for i,l in enumerate(lines) if '\tbl\t' in l]
for i in idx:
    print("----")
    for j in range(max(0,i-5), i+1):
        print("  "+lines[j])
PY
